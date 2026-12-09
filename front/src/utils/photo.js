/**
 * 사진 처리 (핫플 등록)
 * - 업로드 전에 최대 1280px JPEG 로 줄임 (업로드 시간 · 서버 저장 공간 절약)
 * - JPEG EXIF 에서 촬영 날짜와 위치(GPS)를 읽어 폼을 미리 채움
 */
const PHOTO_MAX_SIZE = 1280

/** 사진을 최대 PHOTO_MAX_SIZE 로 줄인 JPEG data URL */
export function resizeImage(file) {
  return new Promise((resolve, reject) => {
    const url = URL.createObjectURL(file)
    const img = new Image()
    img.onload = () => {
      const scale = Math.min(1, PHOTO_MAX_SIZE / Math.max(img.width, img.height))
      const canvas = document.createElement('canvas')
      canvas.width = Math.round(img.width * scale)
      canvas.height = Math.round(img.height * scale)
      canvas.getContext('2d').drawImage(img, 0, 0, canvas.width, canvas.height)
      URL.revokeObjectURL(url)
      resolve(canvas.toDataURL('image/jpeg', 0.8))
    }
    img.onerror = () => {
      URL.revokeObjectURL(url)
      reject(new Error('이미지를 읽을 수 없습니다. JPG 또는 PNG 파일을 올려주세요.'))
    }
    img.src = url
  })
}

/** data URL → Blob (FormData 로 올리기) */
export const dataUrlToBlob = async (dataUrl) => (await fetch(dataUrl)).blob()

/** JPEG EXIF 의 촬영 위치(GPS)와 촬영 날짜 → { lat, lng, date } (없는 값은 생략) */
export async function readExif(file) {
  try {
    const view = new DataView(await file.slice(0, 256 * 1024).arrayBuffer())
    if (view.getUint16(0) !== 0xffd8) return {} // JPEG 아님
    let offset = 2
    while (offset + 10 < view.byteLength) {
      const marker = view.getUint16(offset)
      if ((marker & 0xff00) !== 0xff00) break
      if (marker === 0xffe1 && view.getUint32(offset + 4) === 0x45786966) {
        return parseTiff(view, offset + 10) // "Exif\0\0" 다음이 TIFF 헤더
      }
      offset += 2 + view.getUint16(offset + 2)
    }
  } catch {
    // EXIF 가 깨져 있으면 읽지 않음 (사진 등록에는 문제 없음)
  }
  return {}
}

function parseTiff(view, start) {
  const little = view.getUint16(start) === 0x4949
  const u16 = (o) => view.getUint16(start + o, little)
  const u32 = (o) => view.getUint32(start + o, little)
  const readIfd = (ifdOffset) => {
    const entries = {}
    for (let i = 0; i < u16(ifdOffset); i++) {
      const e = ifdOffset + 2 + i * 12
      entries[u16(e)] = { count: u32(e + 4), valueOffset: e + 8 }
    }
    return entries
  }
  const ascii = ({ count, valueOffset }) => {
    const offset = count > 4 ? u32(valueOffset) : valueOffset
    let text = ''
    for (let i = 0; i < count - 1; i++) text += String.fromCharCode(view.getUint8(start + offset + i))
    return text
  }
  const rationals = ({ count, valueOffset }) => {
    const offset = u32(valueOffset)
    return Array.from({ length: count }, (_, i) => u32(offset + i * 8) / u32(offset + i * 8 + 4))
  }

  const result = {}
  const ifd0 = readIfd(u32(4))
  if (ifd0[0x8769]) {
    const exif = readIfd(u32(ifd0[0x8769].valueOffset))
    const taken = exif[0x9003] && ascii(exif[0x9003]) // "2022:04:30 19:38:45"
    if (/^\d{4}:\d{2}:\d{2}/.test(taken)) result.date = taken.slice(0, 10).replaceAll(':', '-')
  }
  if (ifd0[0x8825]) {
    const gps = readIfd(u32(ifd0[0x8825].valueOffset))
    if (gps[2] && gps[4]) {
      const toDegree = ([d, m, s]) => d + m / 60 + s / 3600
      let lat = toDegree(rationals(gps[2]))
      let lng = toDegree(rationals(gps[4]))
      if (gps[1] && ascii(gps[1]) === 'S') lat = -lat
      if (gps[3] && ascii(gps[3]) === 'W') lng = -lng
      if (Number.isFinite(lat) && Number.isFinite(lng) && (lat !== 0 || lng !== 0)) {
        result.lat = lat
        result.lng = lng
      }
    }
  }
  return result
}
