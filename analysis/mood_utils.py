"""Loading and mapping for the StudentLife mood check-ins (used by 04_mood_trends.ipynb).

Source: Wang et al. (2014), "StudentLife", UbiComp '14. RData copy by D. Fryer on Zenodo,
https://doi.org/10.5281/zenodo.3529253 (CC BY 4.0). Only the two small tables we need are kept
in data/: the PAM mood check-ins and the PHQ-9 survey.
"""
import io
import urllib.request
import zipfile
from pathlib import Path

import numpy as np
import pandas as pd

DATA = Path(__file__).parent / 'data'
PAM_CSV = DATA / 'studentlife_pam.csv'
PHQ_CSV = DATA / 'studentlife_phq9.csv'
ZENODO = 'https://zenodo.org/records/3529253/files/dataset_rds.zip?download=1'

# Photographic Affect Meter (Pollak et al., 2011): a 4x4 grid of photos, numbered row by row from the
# top left. Columns go from unpleasant to pleasant (valence 1-4), rows from high to low energy (arousal 4-1).
PAM_LABELS = {1: 'afraid', 2: 'tense', 3: 'excited', 4: 'delighted',
              5: 'frustrated', 6: 'angry', 7: 'happy', 8: 'glad',
              9: 'miserable', 10: 'sad', 11: 'calm', 12: 'satisfied',
              13: 'gloomy', 14: 'tired', 15: 'sleepy', 16: 'serene'}

# Each PAM photo -> the closest of Kalma's 9 check-in moods (mood_checkin_page.dart).
PAM_TO_KALMA = {'afraid': 'Anxious', 'tense': 'Anxious', 'excited': 'Happy', 'delighted': 'Happy',
                'frustrated': 'Angry', 'angry': 'Angry', 'happy': 'Happy', 'glad': 'Happy',
                'miserable': 'Sad', 'sad': 'Sad', 'calm': 'Calm', 'satisfied': 'Grateful',
                'gloomy': 'Sad', 'tired': 'Tired', 'sleepy': 'Tired', 'serene': 'Calm'}

KALMA_MOODS = ['Happy', 'Calm', 'Grateful', 'Okay', 'Anxious', 'Sad', 'Angry', 'Overwhelmed', 'Tired']


def pam_valence(idx):
    return (np.asarray(idx) - 1) % 4 + 1


def pam_arousal(idx):
    return 4 - (np.asarray(idx) - 1) // 4


def _fetch_from_zenodo():
    """Pull just EMA/PAM.Rds and survey/PHQ-9.Rds out of the 230 MB zip with HTTP range requests."""
    import pyreadr  # only needed the first time
    import tempfile

    class RangeFile(io.RawIOBase):
        def __init__(self, url):
            with urllib.request.urlopen(urllib.request.Request(url, method='HEAD')) as r:
                self.size, self.url = int(r.headers['Content-Length']), r.geturl()
            self.pos = 0
        def seekable(self): return True
        def readable(self): return True
        def tell(self): return self.pos
        def seek(self, off, whence=0):
            self.pos = {0: off, 1: self.pos + off, 2: self.size + off}[whence]
            return self.pos
        def readinto(self, b):
            if self.pos >= self.size: return 0
            end = min(self.pos + len(b), self.size) - 1
            req = urllib.request.Request(self.url, headers={'Range': f'bytes={self.pos}-{end}'})
            data = urllib.request.urlopen(req, timeout=120).read()
            b[:len(data)] = data; self.pos += len(data)
            return len(data)

    z = zipfile.ZipFile(io.BufferedReader(RangeFile(ZENODO), buffer_size=1 << 20))
    out = {}
    for name in ('dataset_rds/EMA/PAM.Rds', 'dataset_rds/survey/PHQ-9.Rds'):
        with tempfile.NamedTemporaryFile(suffix='.Rds', delete=False) as tmp:
            tmp.write(z.read(name))
        out[name] = list(pyreadr.read_r(tmp.name).values())[0]
        Path(tmp.name).unlink()
    DATA.mkdir(exist_ok=True)
    pam = out['dataset_rds/EMA/PAM.Rds']
    pam = pam.assign(uid=pam.uid.astype(int), timestamp=pam.timestamp.astype('int64'),
                     picture_idx=pam.picture_idx.astype(int))
    pam.sort_values(['uid', 'timestamp'])[['uid', 'timestamp', 'picture_idx']].to_csv(PAM_CSV, index=False)
    phq = out['dataset_rds/survey/PHQ-9.Rds']
    phq.assign(uid=phq.uid.astype(int)).to_csv(PHQ_CSV, index=False)


PHQ_POINTS = {'Not at all': 0, 'Several days': 1, 'More than half the days': 2, 'Nearly every day': 3}


def load_pam() -> pd.DataFrame:
    """PAM check-ins with time, valence/arousal and the matching Kalma mood. Downloads if missing."""
    if not PAM_CSV.exists():
        _fetch_from_zenodo()
    pam = pd.read_csv(PAM_CSV)
    pam['time'] = pd.to_datetime(pam.timestamp, unit='s')
    pam['pam'] = pam.picture_idx.map(PAM_LABELS)
    pam['valence'] = pam_valence(pam.picture_idx)
    pam['arousal'] = pam_arousal(pam.picture_idx)
    pam['mood'] = pam.pam.map(PAM_TO_KALMA)
    # Kalma asks "how strong is it?" (1-5). PAM has no such slider, so the most unpleasant column
    # counts as strong (5), the next as moderate (3); pleasant moods get the middle value (3).
    pam['intensity'] = np.where(pam.valence == 1, 5, 3)
    return pam.sort_values(['uid', 'timestamp']).reset_index(drop=True)


def load_phq9() -> pd.DataFrame:
    """PHQ-9 total (0-27) before ('pre') and after ('post') the term, one row per student."""
    if not PHQ_CSV.exists():
        _fetch_from_zenodo()
    phq = pd.read_csv(PHQ_CSV)
    items = [f'Q{i}' for i in range(1, 10)]
    phq['total'] = phq[items].apply(lambda col: col.map(PHQ_POINTS)).sum(axis=1, min_count=9)
    wide = phq.pivot_table(index='uid', columns='type', values='total', aggfunc='first')
    return wide.rename(columns={'pos': 'post'})[['pre', 'post']]
