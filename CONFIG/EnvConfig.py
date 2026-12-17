from pathlib import Path

from decouple import Config, RepositoryEnv

ROOT = Path(__file__).resolve().parents[1]
# variable.env: 일반 설정, secret.env: 비밀값(배포 시 Secret Manager 참조로 주입)
ENV_FILES = (ROOT / "variable.env", ROOT / "secret.env")

_values = {}
for _path in ENV_FILES:
    if _path.exists():
        _values.update(RepositoryEnv(str(_path)).data)

# decouple 조회: 환경변수 → env 파일 순
config = Config(_values)

# Wix API: 계정 단위 API 키 토큰(WIX_API_KEY) 우선, 없으면 Secret Manager 시크릿 이름(WIX_API_KEY_SECRET)으로 조회. 폼 제출은 원래 사이트 기준
WIX_API_KEY = config("WIX_API_KEY", default="")
WIX_API_KEY_SECRET = config("WIX_API_KEY_SECRET", default="")
WIX_ACCOUNT_ID = config("WIX_ACCOUNT_ID", default="")
WIX_FORM_NAMESPACE = config("WIX_FORM_NAMESPACE", default="wix.form_app.form")

# 사이트별 Wix 사이트 ID·문의 폼 ID
WIX_SITES = {
    "smr": {
        "site_id": config("WIX_SITE_ID_SMR", default=""),
        "form_id": config("WIX_FORM_ID_SMR", default=""),
    },
    "seriesk": {
        "site_id": config("WIX_SITE_ID_SERIESK", default=""),
        "form_id": config("WIX_FORM_ID_SERIESK", default=""),
    },
}
