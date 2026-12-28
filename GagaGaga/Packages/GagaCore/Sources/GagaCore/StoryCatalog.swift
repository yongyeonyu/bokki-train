import Foundation

public enum StoryCatalog {
    // MARK: - 18 Region Dual-Perspective Episode Dossiers

    public static let allEpisodeDossiers: [StoryEpisodeDossier] = [
        StoryEpisodeDossier(
            id: "dossier_daegu",
            provinceId: "daegu",
            episodeCode: "EP.01",
            title: "니 아직도 술래가",
            tagline: "소꿉친구 · 반쪽 목걸이 · 3분 전의 첫 약속",
            suspectName: "백동구",
            suspectSpeaker: .donggu,
            policePerspectiveSummary: "첫 출근한 29세 순경 한태수가 추리 유튜버 Q의 도움으로 교동 은장식 절도범을 쫓는다. 아홉 장의 운송장에 찍힌 은색 새를 맞춘 순간, 복면 너머에서 한 이불 덮고 자던 친구 백동구가 드러난다. 태수는 '지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아요'라며 혼자 뒷문으로 나간다.",
            thiefPerspectiveSummary: "서울에서 유통업을 한다는 말을 지키지 못한 동구는 자수하려 이모네 뒷문 약속을 잡는다. 하지만 익명의 제보자가 보낸 2초짜리 음성 — 태수 목소리의 '지원 불러' — 를 듣고 멈춰 선 채 도주한다. 탈출 후 '다신안본다'라는 이름으로 국밥 두 그릇 값을 보낸다.",
            twistSummary: "복면을 벗은 운송책이 태수의 합격 현수막을 자기 돈으로 달아 준 소꿉친구 백동구다. 뒷문 앞 경찰차가 정말 누구를 태우러 왔는지는 18편 서울 최종전까지 봉인된다.",
            keyQuote: "“니 유통한다매!” — “물건이 한 군데 가만있드나?”",
            lifeStageNote: "29세 · 대구중부경찰서 첫 출근"
        ),
        StoryEpisodeDossier(
            id: "dossier_busan",
            provinceId: "busan",
            episodeCode: "EP.02",
            title: "내 동생은 공무원",
            tagline: "친형 · 희생한 장남 · 매달 만 원의 영수증",
            suspectName: "한태식",
            suspectSpeaker: .taesik,
            policePerspectiveSummary: "부산항에서 사라진 선박 부품 운반책의 송금 내역에 태수의 이름이 뜬다. 매달 만 원. 경찰이 태수를 조직 고정 거래처로 의심하는 가운데, 영도대교가 열리고 닫히는 사이 추격전이 벌어진다.",
            thiefPerspectiveSummary: "어머니가 팔았다던 집 소는 없었다. 형 태식은 동생 마지막 학기 등록금과 떼인 퇴직금을 받아 내려 배 회장의 운반책이 됐다. '니가 나중에 내한테 해 준 게 있다 아이가'라며 만 원씩 받던 형은 탈출하면 마지막 만 원을 '이제니돈써'로 돌려준다.",
            twistSummary: "부품 상자의 파란 끈 두 번 매듭과 '전역 D-1' 시계가 휠체어 사진에 함께 찍힌다. 형의 용돈 봉투 두 장 끝 글자는 각각 '수'와 '오'다.",
            keyQuote: "“니 졸업시키고 손 씻을랬다.” — “형, 내 대학원 안 가길 잘했제?”",
            lifeStageNote: "30세 · 형의 희생과 첫 퇴직금의 단서"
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
            thiefPerspectiveSummary: "자신의 하청에서 돈이 샌 걸 아는 배 회장은 '형 태식이한테 주려던 돈을 내가 뗀 게 아니다'라며 이중 운송장으로 시간을 번다. 진짜 밑장을 뺀 손은 대전에 있었다.",
            twistSummary: "장생포에서 간절곶으로 좁혀 오는 이중 수송차 추격 끝에, 배 회장의 돈이 대전 연구실 교수 계좌로 흘러들어 갔음이 드러난다.",
            keyQuote: "“이 바닥에선 묻지 말고 더블로 간다. 근데 밑장 뺀 놈은 따로 있지.”",
            lifeStageNote: "30세 · 울산 조선소 장부와 첫 설계자 단서"
        ),
        StoryEpisodeDossier(
            id: "dossier_daejeon",
            provinceId: "daejeon",
            episodeCode: "EP.04",
            title: "교수님, 제 이름이 또 빠졌습니다",
            tagline: "대학 은사 · 논문 가로채기 · 오타 하나가 남긴 진범",
            suspectName: "은사 교수",
            suspectSpeaker: .professor,
            policePerspectiveSummary: "대덕 연구단지에서 버스 도착 예측 장치와 경진대회 상금이 사라진다. Q가 계산한 도착 시각과 실제 지하철 시각이 어긋나는 사이, 태수는 자신이 졸업 작품으로 짰던 코드의 흔적을 쫓는다.",
            thiefPerspectiveSummary: "교수는 제자가 자기 논문을 훔쳤다며 장치를 들고 달아났지만, 세 사람이 똑같이 틀린 문장 — '대중교통의 핵심은 정시 퇴근이다' — 이 원저자를 폭로한다. 그날 밤 Q의 재연 영상에서 '저 대학원 갈 생각'까지만 잘린 태수의 말이 올라온다.",
            twistSummary: "시연 영상을 찍은 졸업생 명단에 윤해진이 있고, 연구비 영수증 사이에 '인천행 악기 운송비 · 예금주 한태오'가 두 장 끼어 있다.",
            keyQuote: "“자네가 이 시간에 여기 올 줄 알았네.” — “그거 제가 짰잖아요.”",
            lifeStageNote: "31세 · 연구실 동문과 Q의 첫 편집 흔적"
        ),
        StoryEpisodeDossier(
            id: "dossier_gwangju",
            provinceId: "gwangju",
            episodeCode: "EP.05",
            title: "신부 입장, 신랑 퇴장",
            tagline: "고등학교 첫사랑 · 결혼식 난입 · 뒤바뀐 신부",
            suspectName: "소라",
            suspectSpeaker: .sora,
            policePerspectiveSummary: "방송반 첫사랑 소라의 결혼식 사회를 맡은 태수. 신부 입장 순간 옆 전시장 그림이 사라지고, '신부님, 잠깐만요!' 외침에 하객들이 기립 박수를 치는 소동 속에서 흰 드레스 두 벌의 동선을 갈라낸다.",
            thiefPerspectiveSummary: "식장 안 신부는 대역이었다. 진짜 소라는 자기 그림을 다른 작가 이름으로 팔아 온 신랑의 개인전에서 작품을 되찾아 달아난다. 탈출하면 그림이 옆자리에 앉은 신혼여행 사진이 온다.",
            twistSummary: "현장을 지휘하던 무대감독 윤해진이 태수에게 무전기를 건네며 두 사람의 첫 만남이 시작된다. 액자 뒤에는 배 회장의 축하 문구가 적혀 있다.",
            keyQuote: "“신부 잡으실 거예요, 결혼하실 거예요? 조명 달라요.”",
            lifeStageNote: "32세 · 무대감독 윤해진과의 첫 만남"
        ),
        StoryEpisodeDossier(
            id: "dossier_incheon",
            provinceId: "incheon",
            episodeCode: "EP.06",
            title: "나를 잡은 남자",
            tagline: "출생의 비밀 · 일란성 쌍둥이 · 왼손잡이 바이올린",
            suspectName: "한태오",
            suspectSpeaker: .taeo,
            policePerspectiveSummary: "공항에서 고가의 바이올린을 들고 달아난 범인이 태수 얼굴이다. 현장에 도착하자마자 본인이 체포된 태수는 해진의 당황한 얼굴을 보며 초상화 두 개 사이에서 왼손으로 활을 드는 남자를 가려낸다.",
            thiefPerspectiveSummary: "어릴 때 입양된 일란성 쌍둥이 태오. 그가 훔친 악기 케이스 속 사진 뒤엔 형 태식이 눌러 쓴 '둘 다 내 동생'이 남아 있고, 태오 역시 매달 만 원씩 형에게 보내 왔다.",
            twistSummary: "어머니는 영상통화 중 머리를 빗고 돌아와 '방송 나가나?' 묻더니, 가족 단톡방에 태오를 초대하며 첫 메시지로 '큰형한테 만 원 보내라'를 남긴다.",
            keyQuote: "“나 방금 당신한테 안겼는데.” — “나 지금 수갑 차고 있는데.”",
            lifeStageNote: "33세 · 쌍둥이 형제 상봉 · 결혼 전야"
        ),
        StoryEpisodeDossier(
            id: "dossier_gyeongbuk",
            provinceId: "gyeongbuk",
            episodeCode: "EP.07",
            title: "사위가 마음에 안 든 진짜 이유",
            tagline: "상견례 · 김치 따귀 · 수배 전단 속 예비 장모",
            suspectName: "명자",
            suspectSpeaker: .myeongja,
            policePerspectiveSummary: "인천 사건 이듬해 경주 상견례 자리에서 고미술 경매장 금관이 사라진다. 수배 전단을 본 예비 장모 명자에게 배추김치로 뺨을 맞은 태수는 안동·포항으로 갈라지는 운송장을 추적한다.",
            thiefPerspectiveSummary: "명자는 이미 세 번이나 태수가 맡은 사건의 총책이었다. 결혼을 반대한 진짜 이유는 가난도 경찰도 아닌 '내 딸 머리 자른 것도 못 알아볼 눈썰미'다. 탈출하면 '명절에 일 얘기 금지' 혼전 계약서를 보낸다.",
            twistSummary: "사위 쪽 하객 명단의 '강필구'를 본 명자가 동그라미를 친다. 배 회장 휠체어를 밀던 수행기사의 손목에 부산에서 본 '전역 D-1' 시계가 있었다.",
            keyQuote: "“자네, 해진이 오늘 뭐 달라졌나?” — “……어머님이 수배됐습니다.”",
            lifeStageNote: "34세 · 인천 이듬해 · 경주 상견례"
        ),
        StoryEpisodeDossier(
            id: "dossier_gyeongnam",
            provinceId: "gyeongnam",
            episodeCode: "EP.08",
            title: "사장님과 신랑 측 전우 일동",
            tagline: "울산·창원 배 회장 · 진해 군대 동기 · 30만 원 더 많은 축의금",
            suspectName: "배 회장 · 강필구",
            suspectSpeaker: .pilgu,
            policePerspectiveSummary: "창원·거제에선 휠체어에서 벌떡 일어나 금형을 들고 뛰는 전 직장 배 회장을 쫓고, 진해·통영에선 결혼식 축의금 가방을 든 헬멧남을 추격한다. 무전에 '몇 월 군번이야?'를 던지자 관등성명이 반사적으로 튀어나온다.",
            thiefPerspectiveSummary: "배 회장은 추격 중에도 '주행 일지 적으라'며 업무 지시를 내리고, 동기 강필구는 태수 결혼식인 줄 모르고 왔다가 양심이 찔려 자기 축의금 30만 원을 더 넣어 수사를 혼란에 빠뜨린다.",
            twistSummary: "필구가 수행기사 시절 명자에게 받은 시계를 벗어 둔다. 폐백실 구석의 두 번째 보조 카메라를 든 사회자 오민철과, 해진의 세 손가락 신호가 다음 비극을 예고한다.",
            keyQuote: "“태수야, 나 오늘도 니 대신 뛰고 있다.” — “내도 뛰고 있어, 이 자식아!”",
            lifeStageNote: "35세 · 퇴직금 정산과 해진과의 결혼식"
        ),
        StoryEpisodeDossier(
            id: "dossier_jeonbuk",
            provinceId: "jeonbuk",
            episodeCode: "EP.09",
            title: "원수는 돌잔치에서 만난다",
            tagline: "중학교 원수 · 돌반지 도난 · 바뀐 성장 동영상",
            suspectName: "오민철",
            suspectSpeaker: .mincheol,
            policePerspectiveSummary: "딸 한봄의 첫돌 한옥 잔치집에서 돌반지가 사라진다. 사회자는 중학교 때 태수의 고백 편지를 교내 방송으로 읽었던 원수 오민철. 두 잔치의 한복 색과 촬영 시각으로 동선을 가려낸다.",
            thiefPerspectiveSummary: "'아이가 바뀌었습니다' 전화는 병원 아닌 성장 동영상 얘기였다. 바뀐 영상엔 어린 태수가 민철의 편지를 먼저 읽는 장면이 찍혀 있었다. 원조 가해자가 드러난다.",
            twistSummary: "잘못 튼 성장 영상 맨 끝에 '아역 나미란, 촬영 구○희'가 스치고, 경품 자전거를 협찬한 여성이 목까지 지퍼를 올린 채 '아빠가 시켜서 왔다'고 말한다.",
            keyQuote: "“내가 니한테 당한 게 얼만데!” — “그걸 왜 우리 애 돌반지로 정산하노!”",
            lifeStageNote: "36세 · 딸 한봄 첫돌 잔치"
        ),
        StoryEpisodeDossier(
            id: "dossier_jeonnam",
            provinceId: "jeonnam",
            episodeCode: "EP.10",
            title: "회원님, 오늘도 오운완",
            tagline: "자전거 동호회 · 익명의 재벌 2세 · 합법적으로 1억 벌기",
            suspectName: "초보라살살 (배수진)",
            suspectSpeaker: .chobora,
            policePerspectiveSummary: "야근과 육아 사이 새벽 자전거 모임 '거북이'를 나가던 태수. 여수 보석 전시장 강도 사건 직후 동호회 앱에 늘 언덕에서 뒤처지던 '초보라살살'의 최고 기록이 뜬다.",
            thiefPerspectiveSummary: "배 회장의 딸이자 광주 신랑의 누나. 아버지의 후계자 시험 '내 힘으로 1억 벌어 오기'를 몸으로 뛰다가, 가족 단톡방에 '합법적으로'라는 조건이 추가된다. 탈출하면 번개 모임에 경찰 열두 명 데려왔다는 사유로 강퇴한다.",
            twistSummary: "누나가 동생의 장부 문의 전화를 차단하기 직전, 비친 인쇄자 이름이 '차 대리'다. 여백에 조교 시절 밀린 급여를 묻는 손글씨가 적혀 있다.",
            keyQuote: "“맨날 자전거가 무겁다더니.” — “그날그날 금 시세에 따라 좀 달라요.”",
            lifeStageNote: "37세 · 육아와 새벽 자전거 모임"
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
            thiefPerspectiveSummary: "인턴 시절 '진짜최종' 파일에 데인 차 대리는 행정수도 직인과 BRT 시간표를 통째로 쥐고 충북 청주로 판을 넘길 준비를 마친다.",
            twistSummary: "반듯한 도로일수록 조작 자국이 더 선명하다. 조치원역 발령서가 충북 청주 물류회사 83개 체불 파일과 그대로 맞물린다.",
            keyQuote: "“길 반듯한 판일수록 밑장빼기 자국이 더 잘 보이는 법이죠.”",
            lifeStageNote: "38세 · BRT 마스터키와 충북 청주 직통선"
        ),
        StoryEpisodeDossier(
            id: "dossier_chungbuk",
            provinceId: "chungbuk",
            episodeCode: "EP.12",
            title: "인턴은 모든 것을 알고 있다",
            tagline: "첫 인턴 사수 · 사망 오해 · '진짜최종' 83개 파일의 복수",
            suspectName: "차 대리",
            suspectSpeaker: .chaDaeri,
            policePerspectiveSummary: "청주 물류회사 급여 가방의 배달 서명에서 사망한 줄 알고 검은 정장까지 입고 갔던 첫 인턴 사수 차 대리의 필체가 나온다. 청주와 충주에 동시에 뜬 제보를 Q의 제안대로 시간순 정렬해 쫓는다.",
            thiefPerspectiveSummary: "차 대리는 옆 건물로 이직했을 뿐이다. 인턴 시절 태수가 '최종'이라고 저장한 83개 파일 중 임금 체불 장부를 찾아 십수 년 만에 현금과 함께 챙겼다.",
            twistSummary: "차 대리는 태수 교수의 옛 조교였다. 체불 명단 속 구내식당 채권자 이름은 '옥분', 여백에는 '딸 첫 카메라 살 돈. 꼭 받을 것'이라고 적혀 있다.",
            keyQuote: "“진짜최종… 이거쓰세요… 괄호 구…” — “그건 빈 거야!”",
            lifeStageNote: "38세 · 인턴 시절의 빚과 옥분의 카메라"
        ),
        StoryEpisodeDossier(
            id: "dossier_chungnam",
            provinceId: "chungnam",
            episodeCode: "EP.13",
            title: "이모, 늘 먹던 걸로",
            tagline: "단골 식당 브로커 · 14년 외상 장부 · 딸의 카메라 값",
            suspectName: "옥분 이모 · 나미란",
            suspectSpeaker: .okbun,
            policePerspectiveSummary: "천안으로 옮긴 옥분 이모가 '오늘은 오지 마라' 전화한다. CCTV 속 현금 가방 강도가 앞치마에 손을 닦는 익숙한 버릇을 본 태수는, 공주·태안으로 이어지는 나미란의 캠코더 추적과 동시에 14년의 외상 장부를 연다.",
            thiefPerspectiveSummary: "옥분은 전국 운송책들의 밥과 정산을 챙기던 브로커였고, 떼인 돈을 직접 들고 나왔다. 외상 장부 첫 장 '동구 1, 태수 1' 밑엔 지워진 이름 하나가 숨어 있다.",
            twistSummary: "대구 첫 사건 날짜의 전표: '순찰차 두 분, 제육 둘, 포장.' 그리고 딸 첫 카메라 값을 대신 내 준 사람이 태식이었다는 사실과 강원 스키장 배송 주소가 드러난다.",
            keyQuote: "“이모, 어떻게 이럴 수가 있어요?” — “너는 어떻게 14년을 외상 달아?”",
            lifeStageNote: "40세 · 단골집 뒷문 전표의 진실"
        ),
        StoryEpisodeDossier(
            id: "dossier_gangwon",
            provinceId: "gangwon",
            episodeCode: "EP.14",
            title: "아버님, 스키는 처음이시라면서요",
            tagline: "딸 친구 아빠 · 주말 부부 · 눈보라 속 흰색 트럭",
            suspectName: "유찬 아빠",
            suspectSpeaker: .pilgu,
            policePerspectiveSummary: "봄이의 겨울 캠프. 매일 등굣길 교통 봉사를 서던 유찬 아빠가 자선 경매 낙찰금을 들고 선수용 코스로 사라진다. 밤샘 잠복 끝에 서서 졸다 깬 태수 앞에 멈춘 흰색 트럭 기사가 하교 부탁을 건넨다.",
            thiefPerspectiveSummary: "'스키 처음'이라며 두 시간 부츠를 신겨 달랬던 남자와 흰 트럭 기사는 주말 부부다. 잡히든 놓치든 태수는 아이 둘을 데리러 교문으로 달려가고, 거기 해진이 기다린다.",
            twistSummary: "흰 트럭 기사가 보관하던 옥분의 식당 집기에 '학부모 장터로 보내 주세요♡ (예약 대기 3년)' 쪽지가 붙어 있다.",
            keyQuote: "“형사님, 저희 애 오늘 하교 좀 부탁드려요.” — “두 분 다 잡아야 시간이 돼요!”",
            lifeStageNote: "42세 · 봄이 초등학교 겨울 캠프"
        ),
        StoryEpisodeDossier(
            id: "dossier_gyeonggi",
            provinceId: "gyeonggi",
            episodeCode: "EP.15",
            title: "엄마들 단톡방에서 강퇴됐습니다",
            tagline: "학부모 장터 · 하트 말투 협박문 · 이혼 서류와 캠코더",
            suspectName: "학부모 총무 · 윤해진",
            suspectSpeaker: .miran,
            policePerspectiveSummary: "중학생 봄이의 학교 바자회 판매금 도난 사건. 밤마다 '오늘도 그 방에서 만나요♡'를 보내던 총무가 협박문 끝에도 하트를 찍은 바람에 정체가 들통난다. 신도시 곳곳의 제보를 시간순으로 가려낸다.",
            thiefPerspectiveSummary: "오해가 풀려 태수가 웃는 사이, 해진은 세 해째 날짜만 바꾼 결혼기념일 예약권과 이혼 서류를 꺼낸다. '차라리 바람이었으면 쉬는 날이 하루는 있었다는 거잖아.'",
            twistSummary: "총무가 마지막으로 판 물건은 옥분 식당에서 나온 토끼 귀 캠코더. 구매자는 나미란이다. 해진이 그 사진 한 장만 몰래 자기 폰으로 전송한다.",
            keyQuote: "“나 바람 안 피웠다니까.” — “알아. 차라리 그랬으면 하루는 쉬었겠지.”",
            lifeStageNote: "45세 · 세 번 놓친 결혼기념일과 이혼"
        ),
        StoryEpisodeDossier(
            id: "dossier_jeju",
            provinceId: "jeju",
            episodeCode: "EP.16",
            title: "당신은 도망 하나는 잘 치더라",
            tagline: "46세 이혼 직후 · 이혼 부부의 왕관 · 잃어버린 결혼반지",
            suspectName: "윤해진",
            suspectSpeaker: .haejin,
            policePerspectiveSummary: "이혼 도장 직후 딸 봄이가 예약해 준 제주 여행에서 재회한 두 사람. 숙소 기념 왕관을 쓰고 기억상실을 주장하는 해진을 바닷길·내륙길로 추격한다.",
            thiefPerspectiveSummary: "왕관 안쪽엔 결혼식 날 잃어버렸던 반지가 박혀 있었다. 태수가 양육비를 혼잣말하자 '지난달 것도 사흘 늦었어'라며 기억이 단숨에 돌아온다.",
            twistSummary: "왕관 각인 '明' — 외할머니 명자가 반지를 끼워 두고 봄이와 둘만의 여행을 기획했다. 마지막에 봄이가 서울 방송국에서 온 택배 하나를 내밀며 최종장으로 이어진다.",
            keyQuote: "“우리가 어쩌다 이래 됐노?” — “결혼기념일 세 번 다 놓친 게 누구더라.”",
            lifeStageNote: "46세 · 이혼 직후의 제주 · 최종장 전야"
        ),
        StoryEpisodeDossier(
            id: "dossier_ulleungdo",
            provinceId: "ulleungdo",
            episodeCode: "EP.17",
            title: "동해 최동단의 마지막 배",
            tagline: "도동항 절벽 · 나리분지 안개 · 독도 등대 암호판",
            suspectName: "백동구",
            suspectSpeaker: .donggu,
            policePerspectiveSummary: "제주에서 딸 봄이가 건넨 택배의 발송지는 울릉도 도동항이었다. 쾌속선 항로와 나리분지 순환버스를 지나 폭우 속 독도 등대까지 마지막 바닷길을 끊는다.",
            thiefPerspectiveSummary: "뭍에선 도망칠 골목이라도 있지, 바닷길엔 오직 한 배뿐이다. 동구는 서울 방송국 생방송을 앞두고 최동단 등대 배전함의 암호판을 지키며 태수를 부른다.",
            twistSummary: "독도 등대가 Q의 마지막 중계소였음이 밝혀진다. '이제 정말, 더는 잘라 낼 2초도 없네요.' — 남산 생방송 10분 전의 초대장.",
            keyQuote: "“더 물러설 뭍도 없다, 태수야. 서울 가서 판 다 까 버리자.”",
            lifeStageNote: "48세 · 동해 최동단 중계소와 남산 전야"
        ),
        StoryEpisodeDossier(
            id: "dossier_seoul",
            provinceId: "seoul",
            episodeCode: "EP.18",
            title: "그럼 나는 언제 놀아?",
            tagline: "전국 18권역 빅매치 · 생방송 폭로 · Q의 정체 3단 밑장빼기 대반전",
            suspectName: "백동구",
            suspectSpeaker: .donggu,
            policePerspectiveSummary: "서울 방송사에서 은색 새 모양 순금 트로피가 사라지고, 용의자 백동구가 직접 방송국 앞에서 태수를 기다린다. 대구 첫날과 똑같은 3분 전 블랙박스가 아무 설명 없이 다시 떠오르는 최종 전역전.",
            thiefPerspectiveSummary: "형기를 마쳤거나 처음 모습을 드러낸 동구가 트로피 밑판에 담긴 원본 녹음을 내민다. '지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아요' — 2초로 잘린 음성 하나의 진실이 두 친구 사이에 놓인다.",
            twistSummary: "1단: Q = 초등학교 방송부원 구영희(옥분 이모의 딸). 2단: 결혼식 날 세 손가락 신호로 녹화를 끊은 해진의 죄책감과 민철의 보조 카메라. 3단: 옥분 이모가 딸의 편집 전 원본 카드를 직접 내놓는다.",
            keyQuote: "“그날 둘이 밥 먹고 화해하면, 나는 또 빠지잖아.”",
            lifeStageNote: "49세 · 20년 추격의 종지부 · 봄이의 첫 운동화"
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
            payoffDetail: "경북 상견례 하객 명단에서 명자가 먼저 알아보고, 경남 진해 결혼식에서 군대 동기 강필구로 밝혀진다."
        ),
        ForeshadowThread(
            id: "thread_03_wedding_invite",
            fromProvinceId: "gyeongnam",
            toProvinceId: "gwangju",
            clueTitle: "개인전 초대장 앞뒷면",
            setupDetail: "배 회장 차에 실린 '아들 결혼식 겸 신작 개인전' 초대장 구석에 '마이크', 뒷면 광고 모델에 자전거 동호인이 찍혀 있다.",
            payoffDetail: "그림의 원주인은 첫사랑 소라, 뒷면 모델은 전남 자전거 동호회 '초보라살살'(배 회장의 딸)로 회수된다."
        ),
        ForeshadowThread(
            id: "thread_04_two_calls",
            fromProvinceId: "gwangju",
            toProvinceId: "daejeon",
            clueTitle: "예식장의 두 통화",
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
            payoffDetail: "이혼 직후 제주 화해 여행과 과거 결혼식 촬영을 한 줄로 이어 붙인다."
        ),
        ForeshadowThread(
            id: "thread_07_crown_engraving",
            fromProvinceId: "jeju",
            toProvinceId: "gyeongbuk",
            clueTitle: "왕관 안쪽 '明' 각인",
            setupDetail: "해진이 잃어버린 결혼반지가 왕관 안쪽에 박혀 있었고, 여행은 딸 봄이가 예약했다.",
            payoffDetail: "외할머니 명자가 반지를 끼워 두고 기획한 화해 여행이었으며, 이혼의 진짜 사연은 경기에서 밝혀진다."
        ),
        ForeshadowThread(
            id: "thread_08_guest_circle",
            fromProvinceId: "gyeongbuk",
            toProvinceId: "gyeongnam",
            clueTitle: "하객 명단의 동그라미",
            setupDetail: "경북 엔딩 뒤 과거의 명자가 사위 측 하객 명단 '강필구'에 동그라미를 친다.",
            payoffDetail: "진해 결혼식에서 헬멧을 쓴 축의금 절도범이 배 회장을 모시던 군대 동기 강필구로 드러난다."
        ),
        ForeshadowThread(
            id: "thread_09_three_fingers",
            fromProvinceId: "gyeongnam",
            toProvinceId: "seoul",
            clueTitle: "마이크 두 번 · 손가락 세 번",
            setupDetail: "결혼식에서 해진이 폐백실 구석의 두 번째 카메라를 보고 손가락을 세 번 접으며 촬영 중단 신호를 보낸다.",
            payoffDetail: "서울 생방송에서 민철의 보조 카메라 원본이 공개되며 해진이 명단을 넘긴 죄책감과 진심이 2단 반전으로 터진다."
        ),
        ForeshadowThread(
            id: "thread_10_swapped_video",
            fromProvinceId: "jeonbuk",
            toProvinceId: "jeonnam",
            clueTitle: "잘못 튼 성장 동영상과 자전거",
            setupDetail: "전북 돌잔치 영상 끝에 '아역 나미란, 촬영 구○희'가 스치고, 지퍼 올린 여성이 자전거를 협찬한다.",
            payoffDetail: "자전거 협찬인은 전남 '초보라살살'이며, 촬영자 빈칸에 '영'이 들어가 구영희의 이름이 완성된다."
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
            clueTitle: "'순찰차 두 분, 제육 둘, 포장'",
            setupDetail: "충남 외상 장부에서 대구 첫 사건 날짜 전표가 나온다. '웬 여자가 포장값까지 다 냈어.'",
            payoffDetail: "서울 최종전에서 뒷문 경찰차가 동구를 잡으러 온 게 아니라 Q가 주문한 제육 두 그릇을 받으러 왔음이 폭로된다."
        ),
        ForeshadowThread(
            id: "thread_14_heart_note",
            fromProvinceId: "gangwon",
            toProvinceId: "gyeonggi",
            clueTitle: "하트 붙은 장터 쪽지와 토끼 귀",
            setupDetail: "강원 흰 트럭 기사가 보관하던 옥분 식당 집기에 '학부모 장터로 보내 주세요♡' 쪽지가 붙어 있다.",
            payoffDetail: "경기 바자회 총무의 협박문 말투('혼자 오세요♡')가 결정적 증거가 되고, 토끼 귀 캠코더가 나미란에게 넘어간다."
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
            return ("학부모 총무", .miran)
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
