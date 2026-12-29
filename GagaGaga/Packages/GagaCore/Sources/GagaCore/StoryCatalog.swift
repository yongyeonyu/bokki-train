import Foundation

public enum StoryCatalog {
    // MARK: - 18 Region Dual-Perspective Episode Dossiers

    public static let allEpisodeDossiers: [StoryEpisodeDossier] = [
        StoryEpisodeDossier(
            id: "dossier_daegu",
            provinceId: "daegu",
            episodeCode: "EP.01",
            title: "새벽 04:40 교동",
            tagline: "증발한 현금 수송차 · CCTV 2초 공백 · 죽었다던 공범",
            suspectName: "백동구",
            suspectSpeaker: .donggu,
            policePerspectiveSummary: "첫 출근한 형사 한태수가 익명 정보원 Q의 무전을 따라 새벽 04:40 교동 현금 수송차 증발 사건을 쫓는다. 빗속 골목 끝에서 복면을 벗은 마지막 운반책은 죽었다고 보고 올라온 옛 친구 백동구였다.",
            thiefPerspectiveSummary: "배후의 자금 세탁 장부를 들고 빠져나온 동구는 태수와의 단독 접선을 잡았지만, 감청된 2초 무전 — '지원 불러' — 를 듣고 포위망을 뚫고 사라진다. 탈출 직후 '다음 판은 부산이다'라는 쪽지가 남는다.",
            twistSummary: "복면을 벗은 운반책이 소꿉친구 백동구다. 그날 밤 뒷문 앞 포위망을 정말 누가 호출했는지는 EP.18 서울 최종전까지 봉인된다.",
            keyQuote: "“지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아.” — “그럼 목숨 걸고 밟아 봐.”",
            lifeStageNote: "EP.01 · 대구 교동 현금 수송차 증발"
        ),
        StoryEpisodeDossier(
            id: "dossier_busan",
            provinceId: "busan",
            episodeCode: "EP.02",
            title: "영도 부두의 쇠갈고리",
            tagline: "친형 한태식 · 밀수 상자 · 피 묻은 송금 봉투",
            suspectName: "한태식",
            suspectSpeaker: .taesik,
            policePerspectiveSummary: "부산항에서 사라진 밀수 화물의 송금 장부에 태수의 이름이 매달 만 원씩 찍혀 있다. 경찰이 태수를 고정 거래선으로 의심하는 가운데 영도대교가 들리고 내려오는 밤바다 추격전이 벌어진다.",
            thiefPerspectiveSummary: "형 태식은 동생의 빚을 대신 막기 위해 배 회장의 부두 운반책이 됐다. 쇠갈고리를 쥔 손으로 마지막 장부를 지키려 뛰지만, 동생이 직접 영도까지 쫓아온다.",
            twistSummary: "밀수 상자의 파란 끈 두 번 매듭과 '전역 D-1' 시계가 휠체어 사진에 함께 찍힌다. 형의 봉투 두 장 끝 글자는 각각 '수'와 '오'다.",
            keyQuote: "“네가 빚 없이 버틴 건 운이 아니다. 내가 부두에서 밀수 상자 날랐다.”",
            lifeStageNote: "EP.02 · 부산 영도 부두 밀수 라인"
        ),
        StoryEpisodeDossier(
            id: "dossier_ulsan",
            provinceId: "ulsan",
            episodeCode: "EP.03",
            title: "묻고 더블로 간다, 태화강",
            tagline: "조선소 비자금 · 배 회장의 첫 판돈 · 대전으로 이어진 밑장",
            suspectName: "배 회장",
            suspectSpeaker: .baeChairman,
            policePerspectiveSummary: "부산 영도에서 건진 파란 끈 송장의 첫 출처는 울산이었다. 태화강 동해선과 방어진 밤바다를 건너 간절곶 첫해 아래서 배 회장의 이중 장부를 압수한다.",
            thiefPerspectiveSummary: "자신의 하청에서 돈이 샌 걸 아는 배 회장은 이중 운송장으로 시간을 번다. 진짜 밑장을 뺀 손은 대전에 있었다.",
            twistSummary: "장생포에서 간절곶으로 좁혀 오는 이중 수송차 추격 끝에, 배 회장의 돈이 대전 연구실 교수 계좌로 흘러들어 갔음이 드러난다.",
            keyQuote: "“이 바닥에선 묻지 말고 더블로 간다. 근데 밑장 뺀 놈은 따로 있지.”",
            lifeStageNote: "EP.03 · 울산 조선소 장부와 첫 설계자 단서"
        ),
        StoryEpisodeDossier(
            id: "dossier_daejeon",
            provinceId: "daejeon",
            episodeCode: "EP.04",
            title: "잘려 나간 설계도",
            tagline: "대덕 연구단지 · 도난당한 예측 알고리즘 · 2초 편집의 흔적",
            suspectName: "은사 교수",
            suspectSpeaker: .professor,
            policePerspectiveSummary: "대덕 연구단지에서 도주 경로 예측 장치와 비자금 원본이 사라진다. Q가 보낸 좌표와 실제 열차 시각이 어긋나는 사이, 태수는 자신의 옛 코드에 숨겨진 서명을 쫓는다.",
            thiefPerspectiveSummary: "교수는 제자의 설계도를 가로채 암시장에 넘기려다 꼬리가 밟혔다. 그날 밤 Q의 요약 영상에서 '저 판에 낄 생각'까지만 잘린 태수의 말이 올라오며 2초 공백이 드러난다.",
            twistSummary: "시연 기록자 명단에 윤해진이 있고, 연구비 영수증 사이에 '인천행 악기 운송비 · 예금주 한태오'가 두 장 끼어 있다.",
            keyQuote: "“자네가 이 시간에 올 줄 알았네.” — “그 코드, 처음부터 제가 짰습니다.”",
            lifeStageNote: "EP.04 · 대전 연구실과 Q의 첫 편집 흔적"
        ),
        StoryEpisodeDossier(
            id: "dossier_gwangju",
            provinceId: "gwangju",
            episodeCode: "EP.05",
            title: "두 개의 캔버스",
            tagline: "전시장 위작 사건 · 이중 대역 · 무대감독 윤해진",
            suspectName: "소라",
            suspectSpeaker: .sora,
            policePerspectiveSummary: "광주 전시장 개막 직후 진품 명화가 사라지고 똑같은 차림의 용의자 둘이 도심으로 흩어진다. 태수는 두 동선 중 위작을 든 미끼를 가려내야 한다.",
            thiefPerspectiveSummary: "진짜 소라는 자신의 작품을 가로채 자금 세탁에 써 온 갤러리 금고를 털어 달아났다. 현장 조명을 통제하던 윤해진이 태수에게 무전기를 건네며 공조가 시작된다.",
            twistSummary: "액자 뒷면에 배 회장의 비밀 거래 인장이 찍혀 있고, CCTV 기록은 또다시 2초가 비어 있다.",
            keyQuote: "“쫓을 거면 조명 꺼진 쪽부터 막아. 진짜는 어둠으로 빠진다.”",
            lifeStageNote: "EP.05 · 광주 전시장 공조 · 윤해진 합류"
        ),
        StoryEpisodeDossier(
            id: "dossier_incheon",
            provinceId: "incheon",
            episodeCode: "EP.06",
            title: "나를 잡은 남자",
            tagline: "인천공항 밀반출 · 일란성 쌍둥이 · 왼손잡이 활잡이",
            suspectName: "한태오",
            suspectSpeaker: .taeo,
            policePerspectiveSummary: "공항에서 고가의 바이올린과 밀반출 필름을 들고 달아난 범인이 태수와 똑같은 얼굴이다. 현장에 도착하자마자 오인 체포된 태수는 왼손으로 활을 드는 쌍둥이의 흔적을 추적한다.",
            thiefPerspectiveSummary: "어릴 때 해외로 빠진 일란성 쌍둥이 태오. 케이스 안감엔 형 태식이 눌러 쓴 '둘 다 내 동생'과 비자금 계좌 암호가 남아 있다.",
            twistSummary: "태오 역시 매달 만 원씩 형에게 보내 왔으며, 조회수 1회 영상의 발송IP가 인천 부평 중계소와 겹친다.",
            keyQuote: "“방금 내 눈앞에서 도망쳤는데.” — “나 지금 수갑 차고 있는데.”",
            lifeStageNote: "EP.06 · 인천공항 쌍둥이 대치"
        ),
        StoryEpisodeDossier(
            id: "dossier_gyeongbuk",
            provinceId: "gyeongbuk",
            episodeCode: "EP.07",
            title: "암시장의 금관",
            tagline: "고미술 대모 명자 · 위조 경매장 · 안동~포항 세탁망",
            suspectName: "명자",
            suspectSpeaker: .myeongja,
            policePerspectiveSummary: "새벽 안개가 깔린 경주 한옥 경매장에서 금관 모형과 함께 자금 세탁 원본 장부가 사라진다. 태수는 암시장 대모 명자의 동선을 따라 안동·포항으로 갈라지는 운송장을 추적한다.",
            thiefPerspectiveSummary: "명자는 이미 세 번이나 태수의 수사망을 뚫고 빠져나간 총책이다. 금관은 미끼였고 진짜 목표는 배 회장 계열 계좌 명부였다.",
            twistSummary: "거래 명단에 찍힌 수행원 '강필구'의 손목에 부산에서 본 '전역 D-1' 시계가 찍혀 있다.",
            keyQuote: "“세 번이나 내 판에 와서 아직도 뒷면 도장을 못 읽었어?”",
            lifeStageNote: "EP.07 · 경주·안동·포항 암시장 루트"
        ),
        StoryEpisodeDossier(
            id: "dossier_gyeongnam",
            provinceId: "gyeongnam",
            episodeCode: "EP.08",
            title: "부두의 주인과 운전수",
            tagline: "배 회장 · 수행기사 강필구 · 거제~통영 해상 밀수망",
            suspectName: "배 회장 · 강필구",
            suspectSpeaker: .pilgu,
            policePerspectiveSummary: "창원·거제에선 휠체어에서 벌떡 일어나 금형 장부를 들고 뛰는 배 회장을 쫓고, 진주·통영에선 현금 가방을 든 헬멧남 강필구를 추격한다.",
            thiefPerspectiveSummary: "배 회장의 수행기사였던 강필구는 태수의 옛 군대 동기였다. 양쪽을 오가며 빼돌린 자금 흐름이 오민철의 보조 카메라에 고스란히 잡힌다.",
            twistSummary: "필구가 벗어 둔 '전역 D-1' 시계 뒤에서, 오민철의 두 번째 녹화본과 해진의 세 손가락 신호가 다음 판을 예고한다.",
            keyQuote: "“태수야, 나 오늘도 네 대신 뛰고 있다.” — “네가 뛴 길, 전부 봉쇄했다.”",
            lifeStageNote: "EP.08 · 경남 조선소·항만 합동 수사"
        ),
        StoryEpisodeDossier(
            id: "dossier_jeonbuk",
            provinceId: "jeonbuk",
            episodeCode: "EP.09",
            title: "바뀐 테이프의 복수",
            tagline: "브로커 오민철 · 조작된 기록 · 한지 밀서",
            suspectName: "오민철",
            suspectSpeaker: .mincheol,
            policePerspectiveSummary: "전주 남부시장 한옥 창고에서 밀반출 증거 테이프와 현금 다발이 사라진다. 용의자는 과거 태수와 악연으로 얽힌 브로커 오민철.",
            thiefPerspectiveSummary: "바뀐 영상 테이프 속엔 태수가 오래전 놓쳤던 최초의 원본이 숨겨져 있었다. 민철은 복수보다 더 큰 배후의 이름을 미끼로 판을 흔든다.",
            twistSummary: "테이프 마지막 프레임에 '아역 나미란, 촬영 구○희'가 스치고, 익명의 스폰서가 전남 여수 항구까지 자금을 댄다.",
            keyQuote: "“내가 네한테 당한 빚, 이 테이프 한 개로 전부 정산한다.”",
            lifeStageNote: "EP.09 · 전북 한지 밀서와 테이프 교체"
        ),
        StoryEpisodeDossier(
            id: "dossier_jeonnam",
            provinceId: "jeonnam",
            episodeCode: "EP.10",
            title: "여수 밤바다의 설계자",
            tagline: "익명의 후계자 초보라살살 · 보석 전시장 · 1억 판돈",
            suspectName: "초보라살살 (배수진)",
            suspectSpeaker: .chobora,
            policePerspectiveSummary: "여수 보석 전시장 털이 직후 항구 추적 앱에 유령 계정 '초보라살살'의 고속 기록이 뜬다. 태수는 돌산대교와 밤바다 포구를 끊어 좁혀 들어간다.",
            thiefPerspectiveSummary: "배 회장의 딸 배수진. 아버지의 지배권을 차지하기 위한 시험 — '내 힘으로 1억 만들기' — 을 뛰던 그녀가 체불 장부를 손에 쥔다.",
            twistSummary: "통화가 끊기기 직전 화면에 비친 체불 장부 인쇄자 이름이 '차 대리'다. 여백엔 조교 시절 밀린 급여를 묻는 손글씨가 적혀 있다.",
            keyQuote: "“가방이 왜 그렇게 무겁냐고?” — “오늘 밤 금 시세에 따라 좀 달라.”",
            lifeStageNote: "EP.10 · 전남 해상 밀수선과 후계자 시험"
        ),
        StoryEpisodeDossier(
            id: "dossier_sejong",
            provinceId: "sejong",
            episodeCode: "EP.11",
            title: "이응다리 위 도는 패",
            tagline: "행정수도 직인 · 바로타 BRT 순환선 · 조치원 환승 철길",
            suspectName: "차 대리",
            suspectSpeaker: .chaDaeri,
            policePerspectiveSummary: "골목 없는 반듯한 계획도시 세종. 정시 운행 바로타 BRT 신호가 12초씩 어긋난 틈을 짚어 이응다리와 조치원역에서 차 대리의 설계도를 추격한다.",
            thiefPerspectiveSummary: "내부 고발 뒤 자취를 감췄던 차 대리는 행정수도 직인과 BRT 시간표를 통째로 쥐고 충북 청주로 판을 넘길 준비를 마친다.",
            twistSummary: "반듯한 도로일수록 조작 자국이 더 선명하다. 조치원역 발령서가 충북 청주 물류회사 83개 체불 파일과 그대로 맞물린다.",
            keyQuote: "“길 반듯한 판일수록 밑장빼기 자국이 더 잘 보이는 법이죠.”",
            lifeStageNote: "EP.11 · BRT 마스터키와 충북 청주 직통선"
        ),
        StoryEpisodeDossier(
            id: "dossier_chungbuk",
            provinceId: "chungbuk",
            episodeCode: "EP.12",
            title: "죽은 사수의 장부",
            tagline: "첫 사수 차 대리 · 위장 사망 · '진짜최종' 83개 파일",
            suspectName: "차 대리",
            suspectSpeaker: .chaDaeri,
            policePerspectiveSummary: "청주 물류회사 현금 가방의 서명에서 사망 처리됐던 첫 사수 차 대리의 필체가 나온다. 태수는 청주·충주에 동시 접수된 제보를 시간순으로 정렬해 추격한다.",
            thiefPerspectiveSummary: "차 대리는 죽지 않았다. 신분을 지운 채 83개의 비밀 파일을 모아 십수 년 만에 배후의 금고를 통째로 털었다.",
            twistSummary: "차 대리는 대전 교수의 옛 조교였다. 체불 명단 속 구내 채권자 이름은 '옥분', 여백에는 '그 아이 첫 카메라 값, 반드시 회수'라고 적혀 있다.",
            keyQuote: "“진짜최종… 괄호 구… 네가 지운 83개 파일, 오늘 다 깐다.”",
            lifeStageNote: "EP.12 · 청주 물류회사 체불 장부와 비밀 파일"
        ),
        StoryEpisodeDossier(
            id: "dossier_chungnam",
            provinceId: "chungnam",
            episodeCode: "EP.13",
            title: "단골집 뒷문의 브로커",
            tagline: "브로커 옥분 · 14년 정산 장부 · 지워진 세 번째 이름",
            suspectName: "옥분 이모 · 나미란",
            suspectSpeaker: .okbun,
            policePerspectiveSummary: "천안으로 거점을 옮긴 옥분이 '오늘은 오지 마라'고 끊는다. CCTV 속 현금 가방 용의자의 익숙한 손버릇을 알아본 태수가 14년 정산 장부를 연다.",
            thiefPerspectiveSummary: "옥분은 전국 운송책들의 자금을 세탁·정산하던 핵심 브로커였고, 떼인 돈을 직접 회수해 나왔다. 장부 첫 장 '동구 1, 태수 1' 밑엔 지워진 이름이 하나 있다.",
            twistSummary: "대구 첫 사건 날짜의 전표와 함께, 카메라 값을 대신 치른 인물이 태식이었음이 드러나며 강원 설산 배송 주소가 찍힌다.",
            keyQuote: "“이모, 어떻게 이럴 수가 있어요?” — “네가 14년간 모른 척한 판값이야.”",
            lifeStageNote: "EP.13 · 충남 정산 거점과 첫날 전표의 진실"
        ),
        StoryEpisodeDossier(
            id: "dossier_gangwon",
            provinceId: "gangwon",
            episodeCode: "EP.14",
            title: "눈보라 속 흰색 트럭",
            tagline: "강원 설산 도주극 · 이중 신분 · 밀수 중계차",
            suspectName: "유찬 아빠",
            suspectSpeaker: .pilgu,
            policePerspectiveSummary: "폭설이 몰아치는 강원 산악 도로. 평범한 지역 봉사를 가장하던 강필구의 접선책이 경매 낙찰금을 들고 설원으로 사라진다.",
            thiefPerspectiveSummary: "두 개의 신분을 오가며 옥분의 보관 물품을 빼돌린 흰색 트럭 기사. 빙판길과 터널을 갈라 경찰의 시야를 찢는다.",
            twistSummary: "트럭 화물칸 깊숙이 숨겨진 옥분의 옛 금고 열쇠와 함께, 경기도 비밀 경매장 초대장이 발견된다.",
            keyQuote: "“눈보라가 멎기 전에 산을 못 넘으면, 둘 다 이 설원에 묻힌다.”",
            lifeStageNote: "EP.14 · 강원 설원·동해안 야간 추격전"
        ),
        StoryEpisodeDossier(
            id: "dossier_gyeonggi",
            provinceId: "gyeonggi",
            episodeCode: "EP.15",
            title: "하트 찍힌 협박문",
            tagline: "비밀 경매 총무 · 이혼 서류 · 토끼 귀 캠코더",
            suspectName: "비밀 총무 · 윤해진",
            suspectSpeaker: .miran,
            policePerspectiveSummary: "신도시 비밀 경매 판매금 도난 사건. 익명 협박문 끝에 습관처럼 찍은 기호가 결정적 단서가 되며, 태수는 수도권 신도시 곳곳의 제보를 시간순으로 추격한다.",
            thiefPerspectiveSummary: "모든 수사망이 조여 오는 순간, 해진은 세 해째 미뤄 온 결별 서류와 진짜 캠코더 행방을 내놓는다.",
            twistSummary: "총무가 마지막으로 넘긴 물건은 대구 교동에서 사라졌던 토끼 귀 캠코더. 구매자 나미란의 손에서 해진에게 단 한 장의 사진이 넘어간다.",
            keyQuote: "“누구한테도 빚지기 싫어서, 내 손으로 판을 접는 거야.”",
            lifeStageNote: "EP.15 · 수도권 포위망과 캠코더의 행방"
        ),
        StoryEpisodeDossier(
            id: "dossier_jeju",
            provinceId: "jeju",
            episodeCode: "EP.16",
            title: "현무암의 마지막 약속",
            tagline: "결별 직후의 제주 · 반지 각인 · 울릉도발 택배",
            suspectName: "윤해진",
            suspectSpeaker: .haejin,
            policePerspectiveSummary: "모두가 끝났다고 믿었던 직후, 제주로 내려간 태수는 바닷길과 오름길 사이에서 기억을 감춘 해진을 다시 추격한다.",
            thiefPerspectiveSummary: "왕관 안쪽에 숨겨져 있던 마지막 증거 반지와 '明' 각인. 명자가 남긴 단서 덕분에 두 사람은 울릉도 중계소의 좌표를 손에 넣는다.",
            twistSummary: "해안 도로 추격 끝에 건네받은 발신지 불명 택배 — 울릉도 도동항. 최종장을 향한 마지막 바닷길이 열린다.",
            keyQuote: "“도망 하나는 기가 막히네.” — “잡힐 거면 처음부터 안 뛰었어.”",
            lifeStageNote: "EP.16 · 제주 해안 추격 · 울릉도 좌표 확보"
        ),
        StoryEpisodeDossier(
            id: "dossier_ulleungdo",
            provinceId: "ulleungdo",
            episodeCode: "EP.17",
            title: "동해 최동단의 마지막 배",
            tagline: "도동항 절벽 · 나리분지 안개 · 독도 등대 암호판",
            suspectName: "백동구",
            suspectSpeaker: .donggu,
            policePerspectiveSummary: "제주에서 건네받은 택배의 발송지는 울릉도 도동항이었다. 쾌속선 항로와 나리분지 순환버스를 지나 폭우 속 독도 등대까지 마지막 바닷길을 끊는다.",
            thiefPerspectiveSummary: "뭍에선 도망칠 골목이라도 있지, 바닷길엔 오직 한 배뿐이다. 동구는 서울 방송국 생방송을 앞두고 최동단 등대 배전함의 암호판을 지키며 태수를 부른다.",
            twistSummary: "독도 등대가 Q의 마지막 중계소였음이 밝혀진다. '이제 정말, 더는 잘라 낼 2초도 없네요.' — 남산 생방송 10분 전의 초대장.",
            keyQuote: "“더 물러설 뭍도 없다, 태수야. 서울 가서 판 다 까 버리자.”",
            lifeStageNote: "EP.17 · 동해 최동단 중계소와 남산 전야"
        ),
        StoryEpisodeDossier(
            id: "dossier_seoul",
            provinceId: "seoul",
            episodeCode: "EP.18",
            title: "그럼 나는 언제 놀아?",
            tagline: "전국 18권역 빅매치 · 생방송 폭로 · Q의 정체 3단 밑장빼기 대반전",
            suspectName: "백동구",
            suspectSpeaker: .donggu,
            policePerspectiveSummary: "서울 방송사에서 은색 새 모양 순금 트로피가 사라지고, 용의자 백동구가 직접 방송국 앞에서 태수를 기다린다. 대구 첫날과 똑같은 2초 공백 블랙박스가 다시 떠오르는 최종 전역전.",
            thiefPerspectiveSummary: "동구가 트로피 밑판에 담긴 원본 녹음을 내민다. '지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아요' — 2초로 잘린 음성 하나의 진실이 두 사람 사이에 놓인다.",
            twistSummary: "1단: Q = 구영희(옥분 이모의 딸). 2단: 세 손가락 신호로 녹화를 끊은 해진의 죄책감과 민철의 보조 카메라. 3단: 옥분 이모가 편집 전 원본 카드를 직접 내놓는다.",
            keyQuote: "“그날 둘이 화해하고 판 접으면, 나는 또 프레임 밖에 남잖아.”",
            lifeStageNote: "EP.18 · 전국 추격의 종지부 · 남산 생방송"
        )
    ]

    // MARK: - 18 Iconic Foreshadowing Threads

    public static let allForeshadowThreads: [ForeshadowThread] = [
        ForeshadowThread(
            id: "thread_01_blue_knot",
            fromProvinceId: "daegu",
            toProvinceId: "busan",
            clueTitle: "왼쪽 두 번 감은 파란 끈",
            setupDetail: "대구 엔딩 뒤, 옥분이 형 태식이 보낸 부품 상자를 받는다. 송장엔 '한 대리 퇴직금 건', 끈은 왼쪽으로 두 번 감겼다.",
            payoffDetail: "부산과 울산에서 태식이 동생의 떼인 퇴직금을 되찾으려 배 회장의 운반책이 된 진실이 드러난다."
        ),
        ForeshadowThread(
            id: "thread_02_discharge_watch",
            fromProvinceId: "busan",
            toProvinceId: "gyeongnam",
            clueTitle: "'전역 D-1' 각인 시계",
            setupDetail: "부산 부두 사무실 벽의 '배 회장님 쾌유 기원' 사진 속 휠체어 손잡이를 잡은 손목에 '전역 D-1' 시계가 보인다.",
            payoffDetail: "경북 암시장 거래 명단에서 명자가 먼저 알아보고, 경남 진해 부두에서 수행기사 강필구로 밝혀진다."
        ),
        ForeshadowThread(
            id: "thread_03_wedding_invite",
            fromProvinceId: "gyeongnam",
            toProvinceId: "gwangju",
            clueTitle: "VIP 자선 경매 초대장 앞뒷면",
            setupDetail: "배 회장 차에 실린 'VIP 자선 경매 겸 신작 개인전' 초대장 구석에 '마이크', 뒷면 협찬란에 야간 해상 추적 코드가 찍혀 있다.",
            payoffDetail: "그림의 원주인은 소라, 뒷면 코드의 주인은 전남 여수 밤바다의 '초보라살살'(배 회장의 딸)로 회수된다."
        ),
        ForeshadowThread(
            id: "thread_04_two_calls",
            fromProvinceId: "gwangju",
            toProvinceId: "daejeon",
            clueTitle: "전시장의 두 통화",
            setupDetail: "광주 무대감독 해진이 '또 제자 이름 빼셨어요?' 전화하고, 엄마에게 '액자만 얼마 받는지 물어봐라' 문자를 받는다.",
            payoffDetail: "해진의 은사는 태수의 대학 교수였고, 액자 값을 묻던 엄마는 경북의 고미술 감정인 명자였다."
        ),
        ForeshadowThread(
            id: "thread_05_violin_receipt",
            fromProvinceId: "daejeon",
            toProvinceId: "incheon",
            clueTitle: "인천행 악기 운송비 영수증",
            setupDetail: "대전 연구비 영수증 사이에 '인천행 악기 운송비 · 예금주 한태오' 두 장과 '진짜최종 파일 금지 · 차 조교' 메모가 있다.",
            payoffDetail: "교수가 태오를 태수로 착각한 쌍둥이 비밀이 인천에서, 조교의 정체가 충북에서 회수된다."
        ),
        ForeshadowThread(
            id: "thread_06_crown_reservation",
            fromProvinceId: "incheon",
            toProvinceId: "jeju",
            clueTitle: "제주 왕관 연주 예약표",
            setupDetail: "인천 엔딩 뒤 태오의 다음 일정표에 '제주 왕관 제작 기념 연주, 세공 담당 명자'가 적혀 있고 토끼 스티커 카메라가 스친다.",
            payoffDetail: "결별 직후 제주 해안 추격과 과거 방송실 촬영 테이프를 한 줄로 이어 붙인다."
        ),
        ForeshadowThread(
            id: "thread_07_crown_engraving",
            fromProvinceId: "jeju",
            toProvinceId: "gyeongbuk",
            clueTitle: "왕관 안쪽 '明' 각인",
            setupDetail: "해진이 잃어버린 옛 증표 반지가 왕관 안쪽에 박혀 있었고, 배표는 딸 봄이가 남겨 두었다.",
            payoffDetail: "외할머니 명자가 반지를 끼워 두고 설계한 접선이었으며, 결별의 진짜 사연은 경기에서 밝혀진다."
        ),
        ForeshadowThread(
            id: "thread_08_guest_circle",
            fromProvinceId: "gyeongbuk",
            toProvinceId: "gyeongnam",
            clueTitle: "VIP 명단의 동그라미",
            setupDetail: "경북 엔딩 뒤 과거의 명자가 부두 출입 명단 '강필구'에 동그라미를 친다.",
            payoffDetail: "진해 부두에서 헬멧을 쓰고 비자금 가방을 빼돌린 인물이 배 회장을 모시던 군대 동기 강필구로 드러난다."
        ),
        ForeshadowThread(
            id: "thread_09_three_fingers",
            fromProvinceId: "gyeongnam",
            toProvinceId: "seoul",
            clueTitle: "마이크 두 번 · 손가락 세 번",
            setupDetail: "통영 접선소에서 해진이 구석의 두 번째 카메라를 보고 손가락을 세 번 접으며 촬영 중단 신호를 보낸다.",
            payoffDetail: "서울 생방송에서 민철의 보조 카메라 원본이 공개되며 해진이 명단을 넘긴 죄책감과 진심이 2단 반전으로 터진다."
        ),
        ForeshadowThread(
            id: "thread_10_swapped_video",
            fromProvinceId: "jeonbuk",
            toProvinceId: "jeonnam",
            clueTitle: "바뀐 증거 테이프와 해상 코드",
            setupDetail: "전북 증거 테이프 끝에 '아역 나미란, 촬영 구○희'가 스치고, 익명의 스폰서가 여수 항구에 자금을 댄다.",
            payoffDetail: "자금 지원책은 전남 '초보라살살'이며, 촬영자 빈칸에 '영'이 들어가 구영희의 이름이 완성된다."
        ),
        ForeshadowThread(
            id: "thread_11_ledger_printer",
            fromProvinceId: "jeonnam",
            toProvinceId: "chungbuk",
            clueTitle: "차단 직전 비친 장부 인쇄자",
            setupDetail: "초보라살살이 동생 전화를 끊기 직전 비친 체불 장부 하단에 '인쇄자: 차 대리'와 조교 급여 메모가 보인다.",
            payoffDetail: "충북에서 사망한 줄 알았던 인턴 사수 차 대리가 '진짜최종' 83개 파일과 함께 복수극의 주인공으로 돌아온다."
        ),
        ForeshadowThread(
            id: "thread_12_unpaid_meals",
            fromProvinceId: "chungbuk",
            toProvinceId: "chungnam",
            clueTitle: "구내식당 미지급 식대 장부",
            setupDetail: "차 대리의 체불 명단 여백에 채권자 옥분과 '딸 첫 카메라 살 돈. 꼭 받을 것'이 적혀 있다.",
            payoffDetail: "충남에서 태식의 운송 장부와 맞춰지며 카메라 값을 대신 낸 사람이 태식이었다는 사실이 밝혀진다."
        ),
        ForeshadowThread(
            id: "thread_13_pork_receipt",
            fromProvinceId: "chungnam",
            toProvinceId: "seoul",
            clueTitle: "교동 야간 순찰차 교대 영수증",
            setupDetail: "충남 정산 장부에서 대구 첫 사건 날짜 전표가 나온다. '익명의 의뢰인이 허위 신고로 교대차를 세웠다.'",
            payoffDetail: "서울 최종전에서 뒷문 순찰차가 동구를 잡으러 온 게 아니라 Q가 위장 신고로 불러 세운 빈 교대차였음이 폭로된다."
        ),
        ForeshadowThread(
            id: "thread_14_heart_note",
            fromProvinceId: "gangwon",
            toProvinceId: "gyeonggi",
            clueTitle: "하트 붙은 장터 쪽지와 토끼 귀",
            setupDetail: "강원 흰 트럭 화물칸에 보관된 옥분의 금고 열쇠에 '비밀 경매로 넘겨라♡' 쪽지가 붙어 있다.",
            payoffDetail: "경기 비밀 경매 총무의 협박문 말투('혼자 오세요♡')가 결정적 증거가 되고, 토끼 귀 캠코더가 나미란에게 넘어간다."
        ),
        ForeshadowThread(
            id: "thread_15_two_second_cut",
            fromProvinceId: "daegu",
            toProvinceId: "seoul",
            clueTitle: "2초 잘린 음성 · 구영희의 진실",
            setupDetail: "대구에서 동구가 들은 태수의 2초 음성 '지원 불러'와, '한 명 더 있어요'를 외치며 사진을 보던 Q의 조회수 1회 영상.",
            payoffDetail: "서울에서 '지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아요' 원본이 재생되고, 옥분 이모가 딸 구영희의 메모리 카드를 꺼내며 3단 대반전이 완성된다."
        ),
        ForeshadowThread(
            id: "thread_16_ulsan_ledger",
            fromProvinceId: "ulsan",
            toProvinceId: "daejeon",
            clueTitle: "간절곶 우체통 송금표",
            setupDetail: "울산 울주 간절곶 장부 뒷면에 젖은 송금표 한 장이 끼어 있다. 수신처는 '대전 유성 · 대덕 연구단지'.",
            payoffDetail: "배 회장이 뗀 줄 알았던 형 태식의 퇴직금 일부가 대전 은사 교수의 연구실 장부로 넘어간 진실이 드러난다."
        ),
        ForeshadowThread(
            id: "thread_17_sejong_brt",
            fromProvinceId: "sejong",
            toProvinceId: "chungbuk",
            clueTitle: "12초 밀린 BRT 신호와 직인",
            setupDetail: "세종 이응다리 신호표가 12초씩 조작된 황동 마스터키 뒷면에 충북 청주 발령 코드가 각인돼 있다.",
            payoffDetail: "조치원역에서 충북선으로 갈아탄 차 대리가 청주 물류회사에서 '진짜최종_(83)' 파일을 터뜨린다."
        ),
        ForeshadowThread(
            id: "thread_18_dokdo_beacon",
            fromProvinceId: "ulleungdo",
            toProvinceId: "seoul",
            clueTitle: "독도 등대 구리 암호판",
            setupDetail: "울릉도·독도 동도 등대 배전함 뒤에서 전국 17개 권역의 마지막 중계 주파수가 적힌 암호판이 나온다.",
            payoffDetail: "서울 남산 방송국 생방송의 전원을 쥐고 있던 Q가 마지막 2초를 포기하고 판을 전부 공개한다."
        )
    ]

    // MARK: - Lookup Helpers

    public static let spoilerMaskedSuspectProvinces: Set<String> = [
        "daegu", "gyeongbuk", "chungnam", "jeju", "seoul"
    ]

    public static let orderedStoryProvinceIds: [String] = StoryAct.allCases.flatMap(\.provinceIds)

    public static func storyAct(for provinceId: String) -> StoryAct {
        StoryAct.allCases.first(where: { $0.provinceIds.contains(provinceId) }) ?? .act1
    }

    public static func provinceDisplayName(for provinceId: String) -> String {
        switch provinceId {
        case "daegu": return "대구"
        case "busan": return "부산"
        case "ulsan": return "울산"
        case "daejeon": return "대전"
        case "gwangju": return "광주"
        case "incheon": return "인천"
        case "gyeongbuk": return "경북"
        case "gyeongnam": return "경남"
        case "jeonbuk": return "전북"
        case "jeonnam": return "전남"
        case "sejong": return "세종"
        case "chungbuk": return "충북"
        case "chungnam": return "충남"
        case "gangwon": return "강원"
        case "gyeonggi": return "경기"
        case "jeju": return "제주"
        case "ulleungdo": return "울릉도·독도"
        case "seoul": return "서울"
        default: return provinceId
        }
    }

    public static func dossier(for provinceId: String) -> StoryEpisodeDossier? {
        allEpisodeDossiers.first(where: { $0.provinceId == provinceId })
    }

    public static func thiefIdentity(for chapterId: String) -> (label: String, speaker: CharacterSpeaker) {
        if chapterId.hasPrefix("ch0") || chapterId == "daegu_seogu" {
            return ("백동구", .donggu)
        }
        if chapterId.hasPrefix("busan_") {
            return ("한태식", .taesik)
        }
        if chapterId.hasPrefix("ulsan_") {
            return ("배 회장", .baeChairman)
        }
        if chapterId.hasPrefix("daejeon_") {
            return ("은사 교수", .professor)
        }
        if chapterId.hasPrefix("gwangju_") {
            return ("소라", .sora)
        }
        if chapterId.hasPrefix("incheon_") {
            return ("한태오", .taeo)
        }
        if chapterId.hasPrefix("seoul_") {
            return ("백동구", .donggu)
        }
        if chapterId.hasPrefix("gyeongju_") || chapterId.hasPrefix("gb_") {
            return ("명자", .myeongja)
        }
        if chapterId == "gn_changwon" || chapterId == "gn_geoje" {
            return ("배 회장", .baeChairman)
        }
        if chapterId == "gn_jinju" || chapterId == "gn_tongyeong" {
            return ("강필구", .pilgu)
        }
        if chapterId.hasPrefix("jn_") {
            return ("초보라살살", .chobora)
        }
        if chapterId.hasPrefix("jb_") {
            return ("오민철", .mincheol)
        }
        if chapterId.hasPrefix("sejong_") {
            return ("차 대리", .chaDaeri)
        }
        if chapterId.hasPrefix("cb_") {
            return ("차 대리", .chaDaeri)
        }
        if chapterId == "cn_gongju" || chapterId == "cn_taean" {
            return ("나미란", .miran)
        }
        if chapterId == "cn_cheonan" || chapterId == "cn_boryeong" {
            return ("옥분 이모", .okbun)
        }
        if chapterId.hasPrefix("gw_") {
            return ("유찬 아빠", .pilgu)
        }
        if chapterId == "gg_suwon" || chapterId == "gg_yongin" || chapterId == "gg_paju" {
            return ("윤해진", .haejin)
        }
        if chapterId == "gg_seongnam" || chapterId == "gg_goyang" {
            return ("비밀 총무", .miran)
        }
        if chapterId.hasPrefix("jj_") {
            return ("윤해진", .haejin)
        }
        if chapterId.hasPrefix("ulleung_") {
            return ("백동구", .donggu)
        }
        return ("백동구", .donggu)
    }
}
