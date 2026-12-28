# App settings: values that stay the same across runs but could differ per deployment
from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    # Gmail auth
    token_path: str = "secrets/token/token.json"
    credentials_path: str = "secrets/credentials.json"
    local_auth: bool = False  # True: open a browser OAuth flow when the token is invalid

    # Gmail behaviour
    trigger_label: str = "Label_5007763253467252103"
    topic: str = "projects/termailnator-app/topics/gmail-push"
    recipient: str = "watt.f@northeastern.edu"

    # Gemini
    gemini_key_path: str = "secrets/gemini_api_key/gemini_api_key.txt"
    gemini_model: str = "gemini-flash-latest"
    prompt_path: str = "prompts/v2.txt"
