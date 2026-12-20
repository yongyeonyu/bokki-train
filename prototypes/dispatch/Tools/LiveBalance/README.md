# 대구 중구 1장 실시간 AI 대전 검증

테스트용 AI가 플레이어의 조작을 대신하고 상대는 게임 내장 AI가 맡는다. 형사 모드와 도둑 모드는 같은 시드를 사용해도 별개 경기다. 각 승률은 해당 역할을 선택한 쪽의 성적이다. 실제 이용자 승률은 플레이 스타일에 따라 달라질 수 있다.

## 검증 재현

prototypes/dispatch에서 실행한다. 아래 실행에는 조정용 코드가 포함되지 않는다.

```sh
d=$(mktemp -d)
swiftc -O -whole-module-optimization "$PWD"/Sources/{Alley,Chase,Replay,Strategy,Rivals}.swift Tools/LiveBalance/main.swift -o "$d/run"
"$d/run" 3000 51001 > "$d/trials.csv"
"$d/run" 3000 61001 19 > "$d/check.csv"
python3 Tools/LiveBalance/recheck.py "$d/trials.csv" "$d/check.csv" > "$d/final.csv"
python3 Tools/LiveBalance/report.py "$d/final.csv" > "$d/summary.csv"
```

- 단계 5개 × 역할 2개 × 비상금 유무 2개. 조건당 3,000판을 실행한다. 19개 조건은 51001~54000 시드를 쓴다. 비상금 사용 도둑 5단계는 최초 47.7%를 기록해 이 조건의 반응 설정만 수정했고, 해당 3,000판 전체를 61001~64000 시드로 다시 검증했다. 그 조건은 무료와 시드별 일대일 비교가 불가능하다. 실제 결제 없이 한 판 지원 1,000만 원을 적용한다.
- 게임 시간 1/30분마다 판정한다. 지도 1배속에서 게임 내 1분은 첫 60분간 실제 5.6초, 이후 85분까지 2.8초, 막판 1.25초다. 골목에서는 항상 1초다. 추격 전환 확대 0.65초를 포함한다. 도입부와 결과 화면, 기기 지연을 제외한다. 36,000스텝을 넘긴 판은 미종료로 구분하고 시간과 승률 집계에서 제외한다.
- 지도 판단 간격은 게임 내 1.5~3.5분, 골목은 실시간 0.2~0.4초다. Q 조언을 따르는 성향, 방문 후보 시설, 도주 작전, 교란 방식과 변장 시점을 시드별로 바꾼다. 형사 AI는 신고, 잔상, 지연 위치, 블랙박스 방향과 공개된 차량을 사용하며 조건을 충족하면 지원을 요청한다. 시설은 방문 후 사용 가능한 시점에 쓴다.
- 테스트용 AI는 형사와 도둑의 모든 행동을 동일하게 자주 쓰지는 않는다. 형사 역할의 블랙박스 방향 추론은 정답 또는 선택지 중 하나를 고르는 간이 모델이다. 도둑은 차량과 뒷문을 모두 시도한다.
- 원본 CSV의 win은 선택 역할 승리 1, 패배 0, 미종료 -1이다. ending은 체포 0, 차량 탈출 1, 뒷문 탈출 2다. skill_mask는 편의점부터 백화점까지 시설 번호 7~19의 사용 여부를 비트 0~12에 기록한다. wall_ms는 실시간 환산 밀리초다. profile_milli는 판 시작 때 정한 추격 반응 계수의 1,000배다.
- summary의 pct_5_to_7_min은 완료된 판 중 300~420초에 해당하는 비율이다. delta_pp는 측정 승률에서 목표 승률을 뺀 값이다.

## 조정 방식

Tools/Balance의 기존 빌드 5 표는 과거 기록이다. 새 도구의 CALIBRATION 옵션으로 먼저 다양한 반응 속도를 탐색하고, 다음으로 인접한 두 속도에서 동일 조건을 반복한다. fit.py는 각 속도의 표본 평균 사이에서 섞을 비율을 추정한다. 결과는 앱의 timingProfile에 수동 반영한다. 최초 조정 후 형사 비상금 4단계는 인접 구간을 바꿨고 도둑 비상금 5단계는 새 시드 재검증 전에 추가 조정했다. 속도에 따라 골목 이동, 지원 형사 도착 간격, 초급 AI의 픽업 접근 시점이 달라진다. 경기 중에는 누적 승률을 조회하지 않고 실제 체포와 탈출로 승패를 판정한다.

```sh
swiftc -O -whole-module-optimization -D CALIBRATION "$PWD"/Sources/{Alley,Chase,Replay,Strategy,Rivals}.swift Tools/LiveBalance/main.swift -o "$d/fit"
"$d/fit" 1200 34001 pair > "$d/pair.csv"
python3 Tools/LiveBalance/fit.py "$d/pair.csv"
```
