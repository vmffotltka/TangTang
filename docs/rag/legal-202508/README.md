# 생활 분쟁 법률 42종 · 2025년 8월 자료

[articles.jsonl](articles.jsonl)은 로컬 검색 실험용 조문 4,687건입니다. UTF-8로 저장했고 한 줄에 조문 하나가 들어 있습니다. [기존 검색 평가](../eval.py)에 쓰는 127개 청크와 별도로 관리합니다. 서버 기동이나 배치 실행 시 자동으로 적재되지 않습니다.

**현행 여부를 확인한 자료가 아닙니다.** 원본의 법률별 시행일은 서로 다릅니다. 답변에 인용하기 전에는 국가법령정보센터에서 사건 시점에 적용되는 버전과 부칙, 별표를 확인하세요. 원문 링크는 조회 시점의 조문으로 연결될 수 있습니다.

| 분야 | 법률 수 | 조문 수 | 예시 |
| --- | ---: | ---: | --- |
| 기본 | 8 | 2,439 | 민법, 형법, 소액사건심판법 |
| 주거 | 7 | 447 | 주택임대차보호법, 공동주택관리법 |
| 소비 | 8 | 423 | 전자상거래 등에서의 소비자보호에 관한 법률, 제조물 책임법 |
| 노동 | 6 | 364 | 근로기준법, 최저임금법 |
| 디지털 | 5 | 497 | 개인정보 보호법, 저작권법 |
| 생활 | 8 | 517 | 동물보호법, 도로교통법 |

## 출처와 가공 범위

법제처 [국가법령정보 공동활용](https://open.law.go.kr/)에서 수집한 [mosshoon/korean-laws](https://huggingface.co/datasets/mosshoon/korean-laws/tree/b4d1d2c71a1bc25b579e63abe2ef1f22c505e2e5) 자료를 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)에 따라 가공했습니다. 재배포할 때도 출처와 변경 내용, 라이선스 표기를 유지하세요.

- 원본 5,502건 중 [목록](laws.txt)에 있는 법률만 선택하고 분야를 붙였습니다. 분야는 탕탕 실험용 분류입니다.
- 첫 부칙 앞까지 본문을 읽고 편·장·절·관 제목, 삭제된 조문, 본문이 없는 조문을 제외했습니다. 항·호·목은 조문에 남기고 가지 조문은 별도로 분리했습니다.
- id는 법령ID와 조문번호의 조합입니다. 예를 들어 001706:제759조는 민법 제759조입니다. 여러 시점의 파일을 합칠 때는 자료 버전도 키에 포함하세요.
- lawId, lawName, promulgatedOn, effectiveOn은 원본 법령ID, 법령명, 공포일, 시행일입니다. 날짜는 법률 단위입니다. article은 조문번호, text는 번호와 제목을 포함한 본문, sourceUrl은 법령명과 조문번호로 구성한 공식 조회 주소입니다.

## 다시 만들기

[고정 버전의 원본 Parquet](https://huggingface.co/datasets/mosshoon/korean-laws/resolve/b4d1d2c71a1bc25b579e63abe2ef1f22c505e2e5/data/train-00000-of-00001.parquet)을 저장소 밖에 내려받고 저장소 루트에서 아래 명령을 실행합니다. 원본 SHA-256과 법률 목록, 조문 키 중복을 검사한 뒤 같은 폴더의 articles.jsonl을 다시 씁니다. 생성한 파일을 읽을 때는 DuckDB가 필요 없습니다.

~~~sh
python -m pip install duckdb==2.0.1
python -B docs/rag/legal-202508/export.py /path/to/snapshot.parquet
~~~
