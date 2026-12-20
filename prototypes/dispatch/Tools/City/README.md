# 중구 지도 생성기

Node.js와 @resvg/resvg-js 2.6.2를 사용한다. 이 폴더에서 실행한다. 생성기는 새 디렉터리를 사용하며 기존 편집본을 덮어쓰지 않는다.

```sh
npm install --no-save --no-package-lock @resvg/resvg-js@2.6.2
node build.cjs new-map
tmxrasterizer -a new-map/JungGu.tmj new-map/preview.png
```

[편집 안내](JungGu/README.md) · [원본 데이터](../../JUNGGU_MAP.md)
