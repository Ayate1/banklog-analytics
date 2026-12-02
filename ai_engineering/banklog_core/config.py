import os
import re
from dataclasses import dataclass
from dotenv import load_dotenv

load_dotenv()

@dataclass(frozen=True)
class Settings:
    project: str
    dataset: str
    location: str
    model: str
    max_bytes: int

    @classmethod
    def from_env(cls):
        project = os.environ.get('BANKLOG_BQ_PROJECT') or os.environ.get('GOOGLE_CLOUD_PROJECT', '')
        dataset = os.environ.get('BANKLOG_BQ_DATASET', 'banklog_analytics')
        if not re.fullmatch(r'[a-z][a-z0-9-]{4,28}[a-z0-9]', project):
            raise ValueError('BANKLOG_BQ_PROJECT invalide ou absent')
        if not re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*', dataset):
            raise ValueError('BANKLOG_BQ_DATASET invalide')
        max_bytes = int(os.environ.get('BANKLOG_MAX_BYTES', '1073741824'))
        if max_bytes <= 0:
            raise ValueError('BANKLOG_MAX_BYTES doit être positif')
        return cls(project, dataset, os.environ.get('BANKLOG_BQ_LOCATION', 'europe-west9'),
                   os.environ.get('BANKLOG_MODEL', 'gemini-2.5-flash'), max_bytes)
