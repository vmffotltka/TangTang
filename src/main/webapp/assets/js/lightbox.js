/**
 * 사진 크게 보기 (라이트박스)
 * 담당: 현서님 (지도)
 *
 * openLightbox([{ src, caption }], 시작 번호)
 * - ← → 키 / 버튼으로 넘기기, Esc / 바깥 클릭으로 닫기
 * - Bootstrap 모달 위에서 열어도 모달이 같이 닫히지 않도록 열려 있는 모달 안에 붙입니다.
 */

const lightboxState = { items: [], index: 0, opener: null, element: null };

function createLightbox() {
  const element = document.createElement('div');
  element.className = 'lightbox';
  element.setAttribute('role', 'dialog');
  element.setAttribute('aria-modal', 'true');
  element.setAttribute('aria-label', '사진 크게 보기');
  element.innerHTML = `
    <button type="button" class="lightbox-btn lightbox-close" data-lightbox="close" aria-label="닫기">✕</button>
    <button type="button" class="lightbox-btn lightbox-prev" data-lightbox="prev" aria-label="이전 사진">‹</button>
    <figure class="lightbox-figure">
      <img class="lightbox-img" alt="" />
      <figcaption class="lightbox-caption"></figcaption>
    </figure>
    <button type="button" class="lightbox-btn lightbox-next" data-lightbox="next" aria-label="다음 사진">›</button>
    <span class="lightbox-count" aria-live="polite"></span>`;

  element.addEventListener('click', (event) => {
    const action = event.target.closest('[data-lightbox]')?.dataset.lightbox;
    if (action === 'prev') showLightboxItem(lightboxState.index - 1);
    else if (action === 'next') showLightboxItem(lightboxState.index + 1);
    else if (action === 'close' || !event.target.closest('.lightbox-figure')) closeLightbox();
  });
  // 모달 안에서 열렸을 때 Esc 가 모달까지 닫지 않도록 여기서 멈춤
  element.addEventListener('keydown', (event) => {
    if (['Escape', 'ArrowLeft', 'ArrowRight'].includes(event.key)) {
      event.preventDefault();
      event.stopPropagation();
    }
    if (event.key === 'Escape') closeLightbox();
    if (event.key === 'ArrowLeft') showLightboxItem(lightboxState.index - 1);
    if (event.key === 'ArrowRight') showLightboxItem(lightboxState.index + 1);
    if (event.key === 'Tab') {
      // 포커스가 라이트박스 밖으로 나가지 않도록
      const buttons = [...element.querySelectorAll('.lightbox-btn:not([hidden])')];
      const index = buttons.indexOf(document.activeElement);
      event.preventDefault();
      buttons[(index + (event.shiftKey ? -1 : 1) + buttons.length) % buttons.length].focus();
    }
  });
  element.querySelector('.lightbox-img').addEventListener('error', (event) => {
    event.target.alt = '사진을 불러오지 못했습니다.';
  });
  return element;
}

function showLightboxItem(index) {
  const { items, element } = lightboxState;
  lightboxState.index = (index + items.length) % items.length;
  const item = items[lightboxState.index];
  const img = element.querySelector('.lightbox-img');
  img.src = item.src;
  img.alt = item.caption || '사진';
  element.querySelector('.lightbox-caption').textContent = item.caption || '';
  element.querySelector('.lightbox-count').textContent = items.length > 1 ? `${lightboxState.index + 1} / ${items.length}` : '';
  element.querySelectorAll('.lightbox-prev, .lightbox-next').forEach((button) => { button.hidden = items.length < 2; });
}

function openLightbox(items, index = 0) {
  if (items.length === 0) return;
  lightboxState.element ??= createLightbox();
  lightboxState.items = items;
  lightboxState.opener = document.activeElement;

  const container = document.querySelector('.modal.show') ?? document.body;
  container.appendChild(lightboxState.element);
  document.documentElement.classList.add('lightbox-open');
  showLightboxItem(index);
  lightboxState.element.querySelector('.lightbox-close').focus();
}

function closeLightbox() {
  lightboxState.element?.remove();
  document.documentElement.classList.remove('lightbox-open');
  lightboxState.opener?.focus?.();
}
