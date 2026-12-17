from pathlib import Path

from decouple import Config, RepositoryEnv

ROOT = Path(__file__).resolve().parents[1]
# variable.env: 일반 설정, secret.env: 비밀 관련 설정(토큰 자체는 Secret Manager에만 둠)
ENV_FILES = (ROOT / "variable.env", ROOT / "secret.env")

_values = {}
for _path in ENV_FILES:
    if _path.exists():
        _values.update(RepositoryEnv(str(_path)).data)

# decouple 조회: 환경변수 → env 파일 순
config = Config(_values)

# Wix API: 계정 단위 API 키는 Secret Manager 시크릿 이름으로 지정(값은 GcpConfig.get_secret으로 조회), 폼 제출은 원래 사이트 기준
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
