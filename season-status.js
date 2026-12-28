(function (global) {
  'use strict'

  const VALID_STATUSES = ['ACTIVE', 'READONLY', 'CLOSED']

  function normalizeStatus(status) {
    const upper = String(status || 'ACTIVE').trim().toUpperCase()
    return VALID_STATUSES.includes(upper) ? upper : 'ACTIVE'
  }

  function escapeHtml(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;')
  }

  function getStatusMeta(status) {
    const normalized = normalizeStatus(status)
    if (normalized === 'READONLY') {
      return {
        status: 'READONLY',
        label: '읽기전용',
        badgeClass: 'bg-amber-100 text-amber-800 border-amber-200'
      }
    }
    if (normalized === 'CLOSED') {
      return {
        status: 'CLOSED',
        label: '마감',
        badgeClass: 'bg-red-100 text-red-700 border-red-200'
      }
    }
    return {
      status: 'ACTIVE',
      label: '진행중',
      badgeClass: 'bg-emerald-100 text-emerald-800 border-emerald-200'
    }
  }

  async function fetchSeasonInfo(sb, ministryCode) {
    const code = String(ministryCode || '').trim()
    if (!code) return null

    const { data, error } = await sb.from('COMM_CODE')
      .select('code_cd, code_nm, description, status')
      .eq('code_group', 'ministry')
      .eq('code_cd', code)
      .maybeSingle()

    if (error || !data) return null
    return {
      code_cd: data.code_cd,
      code_nm: data.code_nm || data.code_cd,
      description: data.description || '',
      status: normalizeStatus(data.status)
    }
  }

  async function fetchActiveSeasons(sb, excludeCode) {
    const { data, error } = await sb.from('COMM_CODE')
      .select('code_cd, code_nm, description, status')
      .eq('code_group', 'ministry')
      .eq('status', 'ACTIVE')

    if (error || !Array.isArray(data)) return []

    return data
      .filter(s => String(s.code_cd) !== String(excludeCode || ''))
      .sort((a, b) =>
        (a.code_cd || '').localeCompare(b.code_cd || '', 'ko', { numeric: true })
      )
  }

  function buildSeasonHomeUrl(codeCd) {
    const query = `home.html?ministry=${encodeURIComponent(codeCd)}`
    if (location.hostname === 'greatacme.github.io' && /^\/ReadBible2026(\/|$)/i.test(location.pathname)) {
      return `https://greatacme.github.io/ReadBible/${query}`
    }
    return query
  }

  function buildActiveSeasonButtonsHtml(activeSeasons, buttonClass) {
    if (!activeSeasons || activeSeasons.length === 0) return ''
    return activeSeasons.map(s => `
      <a href="${buildSeasonHomeUrl(s.code_cd)}"
         class="${buttonClass}">
        <span class="min-w-0 flex-1 text-left">
          <span class="block font-bold truncate">${escapeHtml(s.code_nm || s.code_cd)}</span>
          ${s.description ? `<span class="block text-xs opacity-80 mt-0.5 truncate">${escapeHtml(s.description)}</span>` : ''}
        </span>
        <span class="flex-shrink-0 font-semibold">→</span>
      </a>
    `).join('')
  }

  async function renderClosedPage(sb, season) {
    const activeSeasons = await fetchActiveSeasons(sb, season.code_cd)
    const seasonName = season.code_nm || season.code_cd
    const activeBtnsHtml = buildActiveSeasonButtonsHtml(
      activeSeasons,
      'w-full flex items-center justify-between gap-3 bg-blue-700 hover:bg-blue-800 text-white px-4 py-3 rounded-xl text-sm shadow-sm transition'
    )

    document.title = `${seasonName} — 시즌 마감`
    document.body.className = 'bg-slate-100 min-h-screen'
    document.body.innerHTML = `
      <header class="bg-blue-900 text-white py-6 shadow-lg">
        <h1 class="text-2xl font-bold tracking-wide text-center">✝ ${escapeHtml(seasonName)}</h1>
        <p class="text-blue-300 text-sm text-center mt-1">시즌 종료 안내</p>
      </header>
      <main class="max-w-lg mx-auto p-4 mt-6">
        <div class="bg-white rounded-2xl shadow-md p-6 sm:p-8 text-center space-y-5 border border-gray-100">
          <div class="text-4xl">🔒</div>
          <div class="space-y-2">
            <h2 class="text-lg font-bold text-gray-800">이 시즌은 마감되었습니다</h2>
            <p class="text-sm text-gray-600 leading-relaxed">
              <strong>${escapeHtml(seasonName)}</strong> 시즌이 종료되어<br/>
              기존 링크로의 접속이 마감되었습니다.
            </p>
            <p class="text-xs text-gray-500 leading-relaxed pt-1">
              휴대폰 바탕화면 바로가기를 사용 중이시라면<br/>
              기존 바로가기를 삭제한 뒤 새 시즌 링크로 다시 추가해 주세요.
            </p>
          </div>
          ${activeBtnsHtml
            ? `<div class="pt-2 space-y-2.5 text-left">
                 <p class="text-xs font-semibold text-gray-500 text-center">진행 중인 새 시즌으로 이동</p>
                 ${activeBtnsHtml}
               </div>`
            : `<div class="bg-slate-50 border border-slate-200 rounded-xl p-3.5 text-xs text-gray-500">
                 새 시즌 링크가 곧 안내될 예정입니다.
               </div>`
          }
        </div>
      </main>
    `
  }

  function showReadOnlyPopup(season, activeSeasons, options) {
    const force = Boolean(options && options.force)
    const storageKey = `readbible_readonly_notice:${season.code_cd}`

    if (!force) {
      try {
        if (sessionStorage.getItem(storageKey) === '1') return
      } catch (_) {}
    }

    const existing = document.getElementById('seasonReadOnlyModal')
    if (existing) existing.remove()

    const seasonName = season.code_nm || season.code_cd
    const activeBtnsHtml = buildActiveSeasonButtonsHtml(
      activeSeasons,
      'w-full flex items-center justify-between gap-3 bg-blue-700 hover:bg-blue-800 text-white px-4 py-2.5 rounded-xl text-sm shadow-sm transition'
    )

    const modal = document.createElement('div')
    modal.id = 'seasonReadOnlyModal'
    modal.className = 'fixed inset-0 bg-black/55 z-50 flex items-center justify-center p-4'
    modal.innerHTML = `
      <div class="bg-white rounded-2xl shadow-2xl p-6 max-w-sm w-full space-y-4">
        <div class="text-center space-y-1.5">
          <div class="text-3xl">📢</div>
          <h3 class="text-base font-bold text-gray-800">읽기 전용 기간 안내</h3>
        </div>
        <div class="bg-amber-50 border border-amber-200 rounded-xl p-3.5 text-xs text-amber-950 leading-relaxed space-y-1.5">
          <p><strong>${escapeHtml(seasonName)}</strong> 시즌은 현재 <strong>읽기 전용</strong> 상태입니다.</p>
          <p>• 기존 통독 기록 조회와 성경 본문 읽기는 가능합니다.</p>
          <p>• 새로운 읽기 체크, 신규 등록, 그룹/개인 설정 변경은 제한됩니다.</p>
          <p>• 완전 마감 이후에는 기존 링크 접속이 종료되니 새 시즌으로 이동해 주세요.</p>
        </div>
        ${activeBtnsHtml
          ? `<div class="space-y-2">
               <p class="text-xs font-semibold text-gray-500 text-center">진행 중인 새 시즌</p>
               ${activeBtnsHtml}
             </div>`
          : ''
        }
        <button id="seasonReadOnlyConfirmBtn" type="button"
          class="w-full border border-gray-300 bg-white hover:bg-gray-50 text-gray-700 font-semibold py-2.5 rounded-xl text-sm transition">
          확인 (기록 조회 계속하기)
        </button>
      </div>
    `

    document.body.appendChild(modal)

    const close = () => {
      try { sessionStorage.setItem(storageKey, '1') } catch (_) {}
      modal.remove()
    }

    modal.querySelector('#seasonReadOnlyConfirmBtn').onclick = close
    modal.addEventListener('click', e => {
      if (e.target === modal) close()
    })
  }

  function insertReadOnlyBanner(season, activeSeasons) {
    if (document.getElementById('seasonReadOnlyBanner')) return

    const banner = document.createElement('div')
    banner.id = 'seasonReadOnlyBanner'
    banner.className = 'bg-amber-50 border-b border-amber-200 text-amber-900 px-4 py-2.5 text-xs'
    banner.innerHTML = `
      <div class="max-w-2xl mx-auto flex flex-wrap items-center justify-between gap-2">
        <div class="flex items-center gap-1.5 min-w-0">
          <span class="font-bold whitespace-nowrap">📖 읽기 전용 시즌</span>
          <span class="text-amber-800">기록 조회만 가능하며 수정·등록은 제한됩니다.</span>
        </div>
        <button id="seasonReadOnlyBannerBtn" type="button"
          class="bg-amber-200/80 hover:bg-amber-300/80 text-amber-950 font-semibold px-2.5 py-1 rounded-lg whitespace-nowrap transition">
          안내 보기
        </button>
      </div>
    `

    const header = document.querySelector('header')
    if (header && header.parentNode) {
      header.insertAdjacentElement('afterend', banner)
    } else {
      document.body.insertAdjacentElement('afterbegin', banner)
    }

    banner.querySelector('#seasonReadOnlyBannerBtn').onclick = () => {
      showReadOnlyPopup(season, activeSeasons, { force: true })
    }
  }

  async function enforceSeasonAccess(sb, ministryCode, options) {
    const season = await fetchSeasonInfo(sb, ministryCode)
    if (!season) {
      location.replace('season.html')
      return null
    }

    if (season.status === 'CLOSED') {
      await renderClosedPage(sb, season)
      return { season, blocked: true, readOnly: true }
    }

    if (season.status === 'READONLY') {
      const activeSeasons = await fetchActiveSeasons(sb, season.code_cd)
      insertReadOnlyBanner(season, activeSeasons)
      if (!options || options.showPopup !== false) {
        showReadOnlyPopup(season, activeSeasons, { force: false })
      }
      return { season, blocked: false, readOnly: true, activeSeasons }
    }

    return { season, blocked: false, readOnly: false }
  }

  global.SeasonStatus = {
    normalizeStatus,
    getStatusMeta,
    fetchSeasonInfo,
    fetchActiveSeasons,
    enforceSeasonAccess,
    showReadOnlyPopup
  }
})(window)
