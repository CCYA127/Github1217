/* ==========================================================================
   辰光 Agent 平台 · UI 原型交互脚本（原生 JavaScript，无依赖）
   ========================================================================== */
(function () {
  'use strict';

  /* ---------- 模拟数据兜底 ---------- */
  var MOCK = window.CG_MOCK || {};

  /* ---------- 权限视角模型 ---------- */
  var BUSINESS_PERMS = [
    'provider:list', 'provider:create', 'provider:update', 'provider:delete', 'provider:test',
    'model:list', 'model:create', 'model:update', 'model:delete',
    'prompt:list', 'prompt:create', 'prompt:update', 'prompt:delete', 'prompt:publish',
    'knowledge:list', 'knowledge:create', 'knowledge:update', 'knowledge:delete',
    'knowledge:document', 'knowledge:segment', 'knowledge:test',
    'tool:list', 'tool:create', 'tool:update', 'tool:delete', 'tool:operate', 'tool:test',
    'agent:list', 'agent:create', 'agent:update', 'agent:delete', 'agent:operate'
  ];
  var LIST_PERMS = [
    'user:list', 'role:list', 'permission:list', 'provider:list', 'model:list',
    'prompt:list', 'knowledge:list', 'tool:list', 'agent:list'
  ];

  var DEMO_VIEW_BY_USER = {
    admin: 'admin',
    operator: 'operator',
    lisi: 'readonly',
    zhangsan: 'custom'
  };

  var VIEWS = {
    admin: {
      label: '管理员', name: 'admin', email: 'admin@example.com', role: '超级管理员',
      isSuperuser: true, permissions: ['*'], avatar: 'A'
    },
    operator: {
      label: '运营人员', name: 'operator', email: 'operator@example.com', role: '运营人员',
      isSuperuser: false, permissions: BUSINESS_PERMS.slice(), avatar: 'O'
    },
    readonly: {
      label: '只读访客', name: 'lisi', email: 'lisi@example.com', role: '只读访客',
      isSuperuser: false, permissions: LIST_PERMS.slice(), avatar: 'L'
    },
    custom: {
      label: '通配角色', name: 'zhangsan', email: 'zhangsan@example.com', role: 'Agent 管理员（agent:*）',
      isSuperuser: false, permissions: ['agent:*'], avatar: 'Z'
    }
  };

  function isSuper(view) {
    return !!(view && (view.isSuperuser || (view.permissions || []).indexOf('*') !== -1));
  }

  function hasPermission(code, view) {
    var v = view || currentView();
    if (!code || typeof code !== 'string') return false;
    var parts = code.split(',').map(function (s) { return s.trim(); }).filter(Boolean);
    if (!parts.length) return false;
    if (isSuper(v)) return true;
    var perms = v.permissions || [];
    return parts.some(function (req) {
      if (req === 'login') return true;
      if (perms.indexOf(req) !== -1) return true;
      if (req.slice(-2) === ':*') {
        var mod = req.slice(0, -2) + ':';
        return perms.some(function (p) { return p.indexOf(mod) === 0; });
      }
      var idx = req.indexOf(':');
      if (idx > 0) return perms.indexOf(req.slice(0, idx) + ':*') !== -1;
      return false;
    });
  }

  function currentView() {
    var key = document.body.getAttribute('data-view') || 'admin';
    return VIEWS[key] || VIEWS.admin;
  }

  /* ---------- 工具 ---------- */
  function $(sel, root) { return (root || document).querySelector(sel); }
  function $$(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }

  function svgIcon(name) {
    var icons = {
      check: '<path d="M20 6 9 17l-5-5"/>',
      alert: '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4M12 17h.01"/>',
      info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
      close: '<path d="M18 6 6 18M6 6l12 12"/>'
    };
    return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + (icons[name] || icons.info) + '</svg>';
  }

  function showToast(message, type) {
    if (!message) return;
    var stack = $('#toastStack');
    if (!stack) {
      stack = document.createElement('div');
      stack.id = 'toastStack';
      stack.className = 'toast-stack';
      stack.setAttribute('aria-live', 'polite');
      document.body.appendChild(stack);
    }
    var t = document.createElement('div');
    t.className = 'toast ' + (type || 'ok');
    t.innerHTML = svgIcon(type === 'warn' ? 'alert' : type === 'alert' ? 'alert' : type === 'info' ? 'info' : 'check');
    var span = document.createElement('span');
    span.textContent = message;
    t.appendChild(span);
    stack.appendChild(t);
    window.setTimeout(function () {
      t.style.opacity = '0';
      t.style.transform = 'translateY(-6px)';
      t.style.transition = 'opacity .2s, transform .2s';
      window.setTimeout(function () { if (t.parentNode) t.parentNode.removeChild(t); }, 220);
    }, 2800);
  }
  window.cgToast = showToast;

  /* ==========================================================================
     权限视角应用
     ========================================================================== */
  function applyView(viewKey, options) {
    var key = VIEWS[viewKey] ? viewKey : 'admin';
    var view = VIEWS[key];
    document.body.setAttribute('data-view', key);

    // 同步视角选择器
    $$('[data-view-select]').forEach(function (sel) { sel.value = key; });
    // 同步原型工具条按钮
    $$('[data-view-btn]').forEach(function (btn) {
      btn.classList.toggle('is-active', btn.getAttribute('data-view-btn') === key);
      btn.setAttribute('aria-pressed', btn.getAttribute('data-view-btn') === key ? 'true' : 'false');
    });

    // 用户信息
    $$('.side-user-meta b, [data-user-name]').forEach(function (el) { el.textContent = view.name; });
    $$('.side-user-meta span, [data-user-email]').forEach(function (el) { el.textContent = view.email; });
    $$('.side-user .avatar, [data-user-avatar]').forEach(function (el) { el.textContent = view.avatar; });
    $$('[data-user-role]').forEach(function (el) { el.textContent = view.role; });
    $$('.topbar-user-name').forEach(function (el) { el.textContent = view.name; });

    // 通用 data-perm 元素
    $$('[data-perm]').forEach(function (el) {
      var ok = hasPermission(el.getAttribute('data-perm'), view);
      el.classList.toggle('is-perm-hidden', !ok);
      if (el.hasAttribute('aria-hidden')) el.setAttribute('aria-hidden', ok ? 'false' : 'true');
    });
    // 需要某权限才能加载的区块（缺少时显示提示）
    $$('[data-missing-perm]').forEach(function (el) {
      var req = el.getAttribute('data-missing-perm');
      el.classList.toggle('is-perm-hidden', hasPermission(req, view));
    });
    // 导航分组：全部子项隐藏则隐藏分组
    $$('.nav-group').forEach(function (group) {
      var subs = $$('.nav-sub [data-perm]', group);
      if (!subs.length) return;
      var anyVisible = subs.some(function (el) { return !el.classList.contains('is-perm-hidden'); });
      group.classList.toggle('is-perm-hidden', !anyVisible);
    });

    // 表格操作列：若整表所有带权限按钮均隐藏，则隐藏操作列
    $$('table[data-perm-table]').forEach(function (table) {
      var permBtns = $$('tbody [data-perm]', table);
      var anyVisible = permBtns.some(function (el) { return !el.classList.contains('is-perm-hidden') && el.getAttribute('data-perm') !== 'login'; });
      var loginBtns = $$('tbody [data-perm="login"]', table);
      if (loginBtns.length) anyVisible = true;
      $$('[data-action-col]', table).forEach(function (cell) { cell.classList.toggle('is-perm-hidden', !anyVisible); });
    });

    // 路由守卫：页面级权限
    applyGuard(view);

    // 侧栏用户区 aria
    if (!options || !options.silent) {
      // 无提示，静态切换保持安静；仅在手动点击时由调用方 toast
    }
    // 记住选择（刷新后保持演示视角）
    if (!options || options.persist !== false) {
      try { window.sessionStorage.setItem('cg_proto_view', key); } catch (e) { /* ignore */ }
    }
  }

  function applyGuard(view) {
    var content = $('.content');
    if (!content || document.body.hasAttribute('data-no-guard')) { if (content) { var gb = $('#guardBlock'); if (gb) gb.parentNode.removeChild(gb); $$(':scope > *', content).forEach(function (el) { el.classList.remove('is-perm-hidden'); }); } return; }
    var required = document.body.getAttribute('data-page-perm');
    var existing = $('#guardBlock');
    if (!required) return;
    var ok = hasPermission(required, view);
    if (ok) {
      if (existing) existing.parentNode.removeChild(existing);
      $$(':scope > *', content).forEach(function (el) { el.classList.remove('is-perm-hidden'); });
      return;
    }
    if (!existing) {
      existing = document.createElement('div');
      existing.id = 'guardBlock';
      existing.className = 'guard-block';
      existing.innerHTML =
        '<div class="forbidden-icon">' +
          '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
            '<rect width="18" height="11" x="3" y="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>' +
          '</svg>' +
        '</div>' +
        '<h2>无权限访问</h2>' +
        '<p>当前身份没有访问该页面所需的权限，请联系管理员开通。后端接口会同步返回业务码 403，前端保留登录态并给出提示。</p>' +
        '<div class="guard-meta"></div>' +
        '<div class="row"><a class="btn btn-primary" href="dashboard.html">返回工作台</a><a class="btn" href="login.html">切换账号</a></div>';
      content.appendChild(existing);
    }
    existing.hidden = false;
    var meta = $('.guard-meta', existing);
    if (meta) {
      meta.textContent = '所需权限 ' + required + ' · 当前身份 ' + view.label + ' · 业务码 403';
    }
    $$(':scope > *', content).forEach(function (el) {
      if (el !== existing) el.classList.add('is-perm-hidden');
    });
  }

  /* ==========================================================================
     初始化：侧栏 / 顶栏 / 原型视角
     ========================================================================== */
  function setupSidebar() {
    $$('.nav-group > .nav-item[data-group-toggle]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var group = btn.closest('.nav-group');
        if (group) group.classList.toggle('is-open');
        btn.setAttribute('aria-expanded', group && group.classList.contains('is-open') ? 'true' : 'false');
      });
    });
    var sideUser = $('.side-user');
    var pop = $('#userPop');
    if (sideUser && pop) {
      sideUser.addEventListener('click', function (e) {
        e.stopPropagation();
        var open = pop.classList.toggle('is-open');
        sideUser.setAttribute('aria-expanded', open ? 'true' : 'false');
      });
      document.addEventListener('click', function (e) {
        if (!pop.contains(e.target) && !sideUser.contains(e.target)) {
          pop.classList.remove('is-open');
          sideUser.setAttribute('aria-expanded', 'false');
        }
      });
      document.addEventListener('keydown', function (e) {
        if (e.key === 'Escape') { pop.classList.remove('is-open'); sideUser.setAttribute('aria-expanded', 'false'); }
      });
    }
  }

  function setupLogoutCleanup() {
    $$('a.logout').forEach(function (a) {
      a.addEventListener('click', function () {
        try { window.sessionStorage.removeItem('cg_proto_view'); } catch (e) { /* ignore */ }
      });
    });
  }

  function setupViewSwitch() {
    var stored = null;
    try { stored = window.sessionStorage.getItem('cg_proto_view'); } catch (e) { /* ignore */ }
    var initial = stored || document.body.getAttribute('data-view') || 'admin';
    if (!VIEWS[initial]) initial = 'admin';
    applyView(initial, { silent: true, persist: false });

    $$('[data-view-select]').forEach(function (sel) {
      sel.addEventListener('change', function () {
        applyView(sel.value);
        showToast('已切换演示视角：' + VIEWS[sel.value].label, 'info');
      });
    });
    $$('[data-view-btn]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var key = btn.getAttribute('data-view-btn');
        applyView(key);
        showToast('已切换演示视角：' + VIEWS[key].label, 'info');
      });
    });
  }

  /* ==========================================================================
     弹窗 / 抽屉 / 下拉
     ========================================================================== */
  function openOverlay(overlay) {
    if (!overlay) return;
    overlay.classList.add('is-open');
    overlay.setAttribute('aria-hidden', 'false');
    var focusable = overlay.querySelector('input:not([type="hidden"]), select, textarea, button');
    if (focusable) window.setTimeout(function () { focusable.focus(); }, 30);
  }
  function closeOverlay(overlay) {
    if (!overlay) return;
    overlay.classList.remove('is-open');
    overlay.setAttribute('aria-hidden', 'true');
  }
  function closeAllOverlays() {
    $$('.overlay.is-open, .sheet.is-open').forEach(function (el) {
      el.classList.remove('is-open');
      el.setAttribute('aria-hidden', 'true');
    });
    document.body.style.overflow = '';
  }

  function setupOverlays() {
    document.addEventListener('click', function (e) {
      var opener = e.target.closest('[data-modal-open]');
      if (opener) {
        e.preventDefault();
        var target = $(opener.getAttribute('data-modal-open'));
        if (!target) return;
        // 动态填充确认删除信息
        if (target.hasAttribute('data-confirm-modal')) {
          var name = opener.getAttribute('data-confirm-name');
          var msg = opener.getAttribute('data-confirm-msg');
          var nameEl = $('[data-confirm-target]', target);
          var msgEl = $('[data-confirm-message]', target);
          var titleEl = $('[data-confirm-title]', target);
          if (nameEl) nameEl.textContent = name || '该项';
          if (msgEl && msg) msgEl.textContent = msg;
          if (titleEl && opener.getAttribute('data-confirm-heading')) titleEl.textContent = opener.getAttribute('data-confirm-heading');
          target.setAttribute('data-row-id', opener.getAttribute('data-row-id') || '');
          target.setAttribute('data-remove-row', opener.getAttribute('data-remove-row') || 'no');
        }
        // 编辑类弹窗动态填充
        var setField = opener.getAttribute('data-fill-name');
        if (setField) {
          var input = $('[data-fill-target="name"]', target);
          if (input) input.value = setField;
        }
        var fillEndpoint = opener.getAttribute('data-fill-endpoint');
        if (fillEndpoint) {
          var ep = $('[data-fill-target="endpoint"]', target);
          if (ep) ep.value = fillEndpoint;
        }
        var fillType = opener.getAttribute('data-fill-type');
        if (fillType) {
          var ty = $('[data-fill-target="type"]', target);
          if (ty) ty.value = fillType;
        }
        var fillDesc = opener.getAttribute('data-fill-desc');
        if (fillDesc) {
          var de = $('[data-fill-target="desc"]', target);
          if (de) de.value = fillDesc;
        }
        openOverlay(target);
        var firstInput = target.querySelector('.modal-body input:not([type="hidden"]):not([disabled]), .modal-body textarea');
        if (firstInput) window.setTimeout(function () { firstInput.focus(); }, 40);
        return;
      }
      var sheetOpener = e.target.closest('[data-sheet-open]');
      if (sheetOpener) {
        e.preventDefault();
        openOverlay($(sheetOpener.getAttribute('data-sheet-open')));
        return;
      }
      var closer = e.target.closest('[data-modal-close], [data-sheet-close]');
      if (closer) {
        e.preventDefault();
        closeOverlay(closer.closest('.overlay, .sheet'));
        return;
      }
      // 点击遮罩空白关闭
      if (e.target.classList && e.target.classList.contains('overlay')) {
        closeOverlay(e.target);
      }
    });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') {
        closeAllOverlays();
        var filterPop = $('#filterPop');
        if (filterPop) filterPop.classList.remove('is-open');
      }
    });
  }

  /* ==========================================================================
     Tab 切换
     ========================================================================== */
  function setupTabs() {
    document.addEventListener('click', function (e) {
      var btn = e.target.closest('[data-tab-btn]');
      if (!btn) return;
      var scope = btn.closest('[data-tab-scope]') || document;
      var id = btn.getAttribute('data-tab-btn');
      $$('[data-tab-btn]', scope).forEach(function (b) {
        var on = b === btn;
        b.classList.toggle('is-active', on);
        b.setAttribute('aria-selected', on ? 'true' : 'false');
      });
      $$('[data-tab-panel]', scope).forEach(function (p) {
        var on = p.getAttribute('data-tab-panel') === id;
        p.classList.toggle('is-active', on);
        p.hidden = !on;
      });
    });
  }

  /* ==========================================================================
     表格筛选 / 搜索
     ========================================================================== */
  function setupTableFilters() {
    $$('[data-filter-scope]').forEach(function (scope) {
      var input = $('[data-filter-input]', scope);
      var selects = $$('[data-filter-select]', scope);
      var table = $('[data-filter-table]', scope) || $('table', scope);
      if (!table) return;
      var rows = $$('tbody tr', table);
      var empty = $('[data-filter-empty]', scope);
      var countEl = $('[data-filter-count]', scope);
      var infoEl = $('[data-filter-info]', scope);
      var pageBtns = $('[data-filter-pager]', scope);
      var total = rows.length;

      function apply() {
        var q = input ? input.value.trim().toLowerCase() : '';
        var visible = 0;
        rows.forEach(function (row) {
          var hay = (row.getAttribute('data-search') || row.textContent || '').toLowerCase();
          var ok = !q || hay.indexOf(q) !== -1;
          if (ok) {
            selects.forEach(function (sel) {
              var key = sel.getAttribute('data-filter-select');
              var val = sel.value;
              if (!val) return;
              var rowVal = (row.getAttribute('data-' + key) || '').toLowerCase();
              if (rowVal.split(' ').indexOf(val.toLowerCase()) === -1) ok = false;
            });
          }
          row.hidden = !ok;
          if (ok) visible++;
        });
        if (countEl) countEl.textContent = String(visible);
        if (infoEl) infoEl.textContent = visible ? ('显示 1-' + visible + ' / 共 ' + (q || selects.some(function (s) { return s.value; }) ? visible : total) + ' 条') : '显示 0 条';
        if (empty) empty.hidden = visible !== 0;
        if (pageBtns) pageBtns.classList.toggle('is-perm-hidden', visible === 0);
        // 若筛选后整表无数据，更新分页
        var tableEmpty = $('[data-filter-empty]', scope);
        if (tableEmpty) tableEmpty.hidden = visible !== 0;
      }
      if (input) input.addEventListener('input', apply);
      selects.forEach(function (sel) { sel.addEventListener('change', apply); });
      apply();
    });
  }

  /* ==========================================================================
     通用 toast 触发 / 复制 / 模拟删除确认
     ========================================================================== */
  function setupActions() {
    document.addEventListener('click', function (e) {
      var t = e.target.closest('[data-toast]');
      if (t) {
        if (t.tagName === 'A' && t.getAttribute('href') && t.getAttribute('href') !== '#') {
          // 仍允许链接跳转，但延迟展示
          window.setTimeout(function () { showToast(t.getAttribute('data-toast'), t.getAttribute('data-toast-type') || 'ok'); }, 120);
        } else {
          e.preventDefault();
          // 模拟按钮 loading
          if (t.hasAttribute('data-loading-text') && !t.disabled) {
            var original = t.innerHTML;
            var lt = t.getAttribute('data-loading-text');
            t.disabled = true;
            t.setAttribute('data-loading', 'true');
            t.innerHTML = '<span class="spinner"></span>' + lt;
            window.setTimeout(function () {
              t.disabled = false;
              t.removeAttribute('data-loading');
              t.innerHTML = original;
              showToast(t.getAttribute('data-toast'), t.getAttribute('data-toast-type') || 'ok');
              if (t.hasAttribute('data-submit-form')) {
                var f = $(t.getAttribute('data-submit-form'));
                if (f) { var ov = t.closest('.overlay'); if (ov) closeOverlay(ov); }
              }
            }, 520);
          } else {
            showToast(t.getAttribute('data-toast'), t.getAttribute('data-toast-type') || 'ok');
          }
        }
        return;
      }

      var copyBtn = e.target.closest('[data-copy]');
      if (copyBtn) {
        e.preventDefault();
        var sourceSel = copyBtn.getAttribute('data-copy');
        var text = sourceSel ? (($(sourceSel) && $(sourceSel).textContent) || '') : copyBtn.getAttribute('data-copy-text') || '';
        text = text.trim();
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).catch(function () {});
        }
        showToast('已复制到剪贴板', 'ok');
        return;
      }

      var confirmYes = e.target.closest('[data-confirm-yes]');
      if (confirmYes) {
        var overlay = confirmYes.closest('.overlay');
        var rowId = overlay && overlay.getAttribute('data-row-id');
        var text = confirmYes.getAttribute('data-toast') || '操作已完成';
        var row = rowId ? document.querySelector('tr[data-row-id="' + rowId + '"], [data-row-id="' + rowId + '"]') : null;
        if (row && overlay && overlay.getAttribute('data-remove-row') !== 'no') {
          row.parentNode.removeChild(row);
          var scope = row.closest('[data-filter-scope]');
          if (scope) {
            var c = $('[data-filter-count]', scope);
            var info = $('[data-filter-info]', scope);
            var left = $$('tbody tr', $('table', scope)).filter(function (r) { return !r.hidden; }).length;
            if (c) c.textContent = String(left);
            if (info) info.textContent = left ? ('显示 1-' + left + ' / 共 ' + left + ' 条') : '显示 0 条';
          }
        }
        closeOverlay(overlay);
        showToast(text, confirmYes.getAttribute('data-toast-type') || 'ok');
        return;
      }

      var rowLink = e.target.closest('tr[data-href]');
      if (rowLink && !e.target.closest('a, button, input, select, label')) {
        var href = rowLink.getAttribute('data-href');
        if (href) window.location.href = href;
      }
    });

    // 密码显示切换
    document.addEventListener('click', function (e) {
      var btn = e.target.closest('[data-toggle-password]');
      if (!btn) return;
      var input = $(btn.getAttribute('data-toggle-password'));
      if (!input) return;
      input.type = input.type === 'password' ? 'text' : 'password';
      btn.textContent = input.type === 'password' ? '显示' : '隐藏';
      btn.setAttribute('aria-label', input.type === 'password' ? '显示密码' : '隐藏密码');
    });
  }

  /* ==========================================================================
     分段控件 / 工作台时间范围
     ========================================================================== */
  function setupSegmented() {
    document.addEventListener('click', function (e) {
      var btn = e.target.closest('[data-seg]');
      if (!btn) return;
      var wrap = btn.closest('[data-segmented]');
      if (!wrap) return;
      $$('[data-seg]', wrap).forEach(function (b) { b.classList.toggle('is-active', b === btn); });
      var key = btn.getAttribute('data-seg');
      // 更新带 data-range-values 的数值
      $$('[data-range-values]').forEach(function (el) {
        var map;
        try { map = JSON.parse(el.getAttribute('data-range-values')); } catch (err) { return; }
        if (map && Object.prototype.hasOwnProperty.call(map, key)) {
          var unit = el.querySelector('small');
          var text = map[key];
          if (unit) {
            el.firstChild.nodeValue = text + ' ';
          } else {
            el.textContent = text;
          }
        }
      });
      var label = $('[data-range-label]', wrap);
      if (label) label.textContent = btn.textContent.trim();
      if (wrap.hasAttribute('data-range-toast')) {
        showToast('已切换时间范围：' + btn.textContent.trim(), 'info');
      }
    });
  }

  /* ==========================================================================
     页面级交互
     ========================================================================== */
  function setupGlobalSearch() {
    $$('[data-global-search]').forEach(function (input) {
      input.addEventListener('keydown', function (e) {
        if (e.key === 'Enter') {
          e.preventDefault();
          var v = input.value.trim();
          showToast(v ? '原型演示：全局搜索「' + v + '」' : '请输入搜索关键词', v ? 'info' : 'warn');
        }
      });
    });
    $$('[data-bell]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        showToast('3 条未读通知：1 条告警、2 条系统消息', 'info');
      });
    });
  }

  function setupLogin() {
    var form = $('#loginForm');
    if (!form) return;
    var captchaEl = $('.captcha-code', form);
    var captchaInput = $('#captchaCode', form);
    var errorEl = $('#loginError', form);
    var errorText = $('#loginErrorText', form);
    var refreshBtn = $('#captchaRefresh', form);
    var captchaBox = $('#captchaImage', form);
    var submitBtn = $('#loginSubmit', form);
    var current = (captchaEl && captchaEl.textContent.trim()) || '7K3P';

    function randCode() {
      var chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      var out = '';
      for (var i = 0; i < 4; i++) out += chars.charAt(Math.floor(Math.random() * chars.length));
      return out;
    }
    function refresh() {
      current = randCode();
      if (captchaEl) captchaEl.textContent = current;
      if (captchaInput) captchaInput.value = '';
    }
    function showError(msg) {
      if (errorEl && errorText) { errorText.textContent = msg; errorEl.hidden = false; }
    }
    function hideError() { if (errorEl) errorEl.hidden = true; }

    if (refreshBtn) refreshBtn.addEventListener('click', function () { refresh(); hideError(); showToast('验证码已刷新', 'info'); });
    if (captchaBox) captchaBox.addEventListener('click', function () { refresh(); hideError(); });

    $$('[data-fill-demo]', form).forEach(function (btn) {
      btn.addEventListener('click', function () {
        $('#username', form).value = btn.getAttribute('data-fill-demo') || 'admin';
        $('#password', form).value = '123456';
        if (captchaInput) captchaInput.value = current;
        hideError();
        showToast('已填入演示账号，点击登录进入工作台', 'info');
      });
    });
    if (captchaInput) captchaInput.addEventListener('input', hideError);

    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var u = $('#username', form).value.trim();
      var p = $('#password', form).value;
      var c = captchaInput ? captchaInput.value.trim() : '';
      hideError();
      if (!u || !p) { showError('请输入用户名和密码'); return; }
      if (!c) { showError('请输入验证码'); return; }
      if (p !== '123456') { showError('密码错误，请检查后重试（业务码 10003）'); refresh(); return; }
      if (c.toUpperCase() !== current.toUpperCase()) { showError('验证码错误或已过期，请重新输入（业务码 10001）'); refresh(); return; }
      form.classList.add('is-loading');
      if (submitBtn) submitBtn.disabled = true;
      window.setTimeout(function () {
        var viewKey = DEMO_VIEW_BY_USER[u.toLowerCase()] || 'admin';
        try { window.sessionStorage.setItem('cg_proto_view', viewKey); } catch (err) { /* ignore */ }
        window.location.href = 'dashboard.html';
      }, 750);
    });
  }

  function setupProfileEdit() {
    var root = $('[data-profile-root]');
    if (!root) return;
    var view = $('[data-profile-view]', root);
    var edit = $('[data-profile-edit]', root);
    var triggers = $$('[data-profile-edit-toggle]');
    function setEdit(on) {
      if (view) view.hidden = on;
      if (edit) edit.hidden = !on;
      triggers.forEach(function (b) {
        if (b.getAttribute('data-profile-edit-toggle') === 'on') b.hidden = on;
      });
    }
    triggers.forEach(function (btn) {
      btn.addEventListener('click', function () {
        var mode = btn.getAttribute('data-profile-edit-toggle');
        if (mode === 'on') setEdit(true);
        if (mode === 'cancel') { setEdit(false); showToast('已取消编辑', 'info'); }
        if (mode === 'save') {
          var inputs = $$('[data-profile-input]', root);
          var name = $('[data-profile-name]', root);
          var email = $('[data-profile-email]', root);
          var emailInput = $('[data-profile-input="email"]', root);
          var nameInput = $('[data-profile-input="name"]', root);
          if (name && nameInput) name.textContent = nameInput.value || name.textContent;
          if (email && emailInput) email.textContent = emailInput.value || email.textContent;
          if (emailInput && emailInput.value && emailInput.value.indexOf('@') === -1) {
            showToast('请输入有效的邮箱地址', 'warn');
            return;
          }
          setEdit(false);
          showToast('个人资料已保存（演示环境仅保存在本地）', 'ok');
        }
      });
    });
  }

  function setupPasswordForm() {
    var form = $('#passwordForm');
    if (!form) return;
    var err = $('#passwordError', form);
    var resetBtn = $('[data-pw-reset]', form);
    if (resetBtn) resetBtn.addEventListener('click', function () {
      form.reset();
      var bars = $$('.pw-strength i', form);
      bars.forEach(function (b) { b.className = ''; });
      if (err) err.hidden = true;
      showToast('已清空输入', 'info');
    });
    var bars = $$('.pw-strength i', form);
    var newInput = $('#newPassword', form);
    function strength(v) {
      var score = 0;
      if (v.length >= 8) score++;
      if (/[A-Z]/.test(v) && /[a-z]/.test(v)) score++;
      if (/\d/.test(v)) score++;
      if (/[^A-Za-z0-9]/.test(v)) score++;
      bars.forEach(function (b, i) {
        b.className = i < score ? (score >= 3 ? 'strong' : score === 2 ? 'mid' : 'on') : '';
      });
    }
    if (newInput) newInput.addEventListener('input', function () { strength(newInput.value); });
    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var cur = $('#currentPassword', form).value;
      var nw = newInput ? newInput.value : '';
      var cf = $('#confirmPassword', form).value;
      function setErr(msg) { if (!err) return; var sp = err.querySelector('span'); if (sp) sp.textContent = msg; else err.textContent = msg; err.hidden = false; }
      if (!cur) { setErr('请输入当前密码'); return; }
      if (nw.length < 8) { setErr('新密码至少 8 位，建议包含大小写字母与数字'); return; }
      if (nw !== cf) { setErr('两次输入的新密码不一致'); return; }
      var errSpan = err ? err.querySelector('span') : null;
      if (err && !errSpan) err.hidden = true;
      var btn = $('button[type="submit"]', form);
      if (btn) { btn.disabled = true; btn.innerHTML = '<span class="spinner"></span>更新中...'; }
      window.setTimeout(function () {
        if (btn) { btn.disabled = false; btn.textContent = '更新密码'; }
        form.reset();
        strength('');
        showToast('密码已更新（演示环境不会真实修改）', 'ok');
      }, 700);
    });
  }

  function setupChat(opt) {
    var form = $(opt.form);
    if (!form) return;
    var input = $(opt.input);
    var body = $(opt.body);
    if (!form || !input || !body) return;
    function scroll() { body.scrollTop = body.scrollHeight; }
    function append(role, html) {
      var wrap = document.createElement('div');
      wrap.className = 'msg ' + (role === 'user' ? 'msg-user' : 'msg-agent');
      var avatar = document.createElement('div');
      avatar.className = 'msg-avatar';
      avatar.textContent = role === 'user' ? '你' : opt.badge || 'AI';
      var bubble = document.createElement('div');
      bubble.className = 'msg-bubble';
      bubble.innerHTML = html;
      var meta = document.createElement('div');
      meta.className = 'msg-meta';
      meta.textContent = role === 'user' ? '刚刚' : (opt.model || 'GPT-4o') + ' · 刚刚';
      var holder = document.createElement('div');
      holder.appendChild(bubble);
      holder.appendChild(meta);
      wrap.appendChild(avatar);
      wrap.appendChild(holder);
      body.appendChild(wrap);
      scroll();
      return wrap;
    }
    function send(text) {
      if (!text) return;
      append('user', escapeHtml(text));
      input.value = '';
      var typing = append('agent', '<span class="spinner" style="display:inline-block;vertical-align:-2px;margin-right:6px"></span>正在生成回复...');
      window.setTimeout(function () {
        if (typing && typing.parentNode) typing.parentNode.removeChild(typing);
        var reply = typeof opt.reply === 'function' ? opt.reply(text) : opt.reply;
        append('agent', reply);
      }, 650);
    }
    form.addEventListener('submit', function (e) { e.preventDefault(); send(input.value.trim()); });
    $$('[data-suggest]').forEach(function (btn) {
      btn.addEventListener('click', function () { send(btn.getAttribute('data-suggest')); });
    });
  }

  function escapeHtml(s) {
    return String(s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  function setupKnowledgeTest() {
    var form = $('#kbTestForm');
    if (!form) return;
    var results = $('#kbResults');
    var empty = $('#kbResultEmpty');
    var loading = $('#kbResultLoading');
    var counts = $('#kbResultCount');
    var btn = $('#kbTestBtn', form);
    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var q = $('#kbQuery', form).value.trim();
      if (!q) { showToast('请输入查询内容', 'warn'); $('#kbQuery', form).focus(); return; }
      if (empty) empty.hidden = true;
      if (results) results.hidden = true;
      if (loading) loading.hidden = false;
      if (btn) { btn.disabled = true; btn.innerHTML = '<span class="spinner"></span>检索中...'; }
      window.setTimeout(function () {
        if (loading) loading.hidden = true;
        if (results) results.hidden = false;
        if (btn) { btn.disabled = false; btn.textContent = '开始检索'; }
        if (counts) counts.textContent = q;
        showToast('检索完成，命中 5 个相关分段', 'ok');
      }, 800);
    });
    $$('[data-kb-sample]').forEach(function (b) {
      b.addEventListener('click', function () {
        var ta = $('#kbQuery');
        if (ta) { ta.value = b.getAttribute('data-kb-sample'); ta.focus(); }
      });
    });
    var strategy = $('#kbStrategy');
    if (strategy) strategy.addEventListener('change', function () {
      showToast('检索策略切换为：' + strategy.options[strategy.selectedIndex].text, 'info');
    });
  }

  function setupToolTest() {
    var form = $('#toolTestForm');
    if (!form) return;
    var result = $('#toolTestResult');
    var btn = $('#toolTestBtn', form);
    form.addEventListener('submit', function (e) {
      e.preventDefault();
      var raw = $('#toolInput', form).value.trim();
      try { JSON.parse(raw || '{}'); } catch (err) { showToast('请输入合法的 JSON 参数', 'warn'); return; }
      if (result) result.hidden = true;
      if (btn) { btn.disabled = true; btn.innerHTML = '<span class="spinner"></span>执行中...'; }
      window.setTimeout(function () {
        if (btn) { btn.disabled = false; btn.textContent = '执行测试'; }
        if (result) { result.hidden = false; result.scrollIntoView({ behavior: 'smooth', block: 'nearest' }); }
        showToast('工具执行成功，耗时 245 ms', 'ok');
      }, 600);
    });
  }

  function setupPromptTest() {
    var btn = $('#promptTestBtn');
    if (!btn) return;
    btn.addEventListener('click', function () {
      var out = $('#promptTestOutput');
      if (!out) return;
      btn.disabled = true; btn.innerHTML = '<span class="spinner"></span>生成中...';
      window.setTimeout(function () {
        btn.disabled = false; btn.textContent = '发送测试';
        out.hidden = false;
        showToast('测试完成，模拟响应已生成', 'ok');
      }, 700);
    });
    var previewBtn = $('#promptRefreshPreview');
    if (previewBtn) previewBtn.addEventListener('click', function () {
      showToast('预览已按示例变量重新渲染', 'info');
    });
  }

  function setupAnnotation() {
    $$('.annotation .stars button').forEach(function (b, idx, all) {
      b.addEventListener('click', function () {
        all.forEach(function (x, i) { x.classList.toggle('on', i <= idx); });
        showToast('评分已设为 ' + (idx + 1) + ' 星', 'info');
      });
    });
    $$('.anno-tag[data-anno-tag]').forEach(function (tag) {
      tag.addEventListener('click', function () { tag.classList.toggle('is-on'); });
    });
  }

  function setupAgentMonitorRange() {
    // 通用 data-seg 已处理；此处更新监控数字
    var wrap = $('#monitorRange');
    if (!wrap) return;
    var map = {
      '24h': { calls: '1,842', rate: '98.7%', latency: '1.21s', tokens: '326K' },
      '7d': { calls: '12,847', rate: '98.5%', latency: '1.28s', tokens: '2.3M' },
      '30d': { calls: '54,210', rate: '98.2%', latency: '1.31s', tokens: '9.8M' }
    };
    $$('[data-seg]', wrap).forEach(function (b) {
      b.addEventListener('click', function () {
        var m = map[b.getAttribute('data-seg')];
        if (!m) return;
        $$('[data-monitor-stat]').forEach(function (el) {
          var k = el.getAttribute('data-monitor-stat');
          if (m[k]) el.textContent = m[k];
        });
      });
    });
  }

  function setupPromptEdit() {
    // 标签输入演示
    var tagInput = $('[data-tag-input]');
    if (tagInput) {
      var input = $('input', tagInput);
      if (input) input.addEventListener('keydown', function (e) {
        if (e.key === 'Enter' && input.value.trim()) {
          e.preventDefault();
          var chip = document.createElement('span');
          chip.className = 'chip chip-outline';
          chip.textContent = input.value.trim();
          tagInput.insertBefore(chip, input);
          input.value = '';
        }
      });
    }
  }

  function setupKnowledgeCreateRange() {
    $$('[data-sync-range]').forEach(function (range) {
      var out = $(range.getAttribute('data-sync-range'));
      if (!out) return;
      range.addEventListener('input', function () { out.textContent = range.value; });
    });
  }

  function setupPermissionsFilter() {
    var scope = $('[data-perm-filter-scope]');
    if (!scope) return;
    var table = $('[data-filter-table]', scope);
    var rows = table ? $$('tbody tr', table) : [];
    var tabs = $$('[data-mod-tab]', scope);
    var input = $('[data-filter-input]', scope);
    var countEl = $('[data-filter-count]', scope);
    var empty = $('[data-filter-empty]', scope);
    var info = $('[data-filter-info]', scope);
    var pagerBtns = $$('[data-filter-pager] button', scope);
    var pageSize = 10;
    var state = { module: '', page: 1 };
    function apply() {
      var q = input ? input.value.trim().toLowerCase() : '';
      var matched = [];
      rows.forEach(function (row) {
        var mod = row.getAttribute('data-module') || '';
        var hay = (row.getAttribute('data-search') || row.textContent || '').toLowerCase();
        var ok = (!state.module || mod === state.module) && (!q || hay.indexOf(q) !== -1);
        if (ok) matched.push(row);
        row.hidden = true;
      });
      var pages = Math.max(1, Math.ceil(matched.length / pageSize));
      if (state.page > pages) state.page = pages;
      var start = (state.page - 1) * pageSize;
      matched.slice(start, start + pageSize).forEach(function (row) { row.hidden = false; });
      if (countEl) countEl.textContent = String(matched.length);
      if (empty) empty.hidden = matched.length !== 0;
      if (info) info.textContent = matched.length ? ('显示 ' + (start + 1) + '-' + Math.min(start + pageSize, matched.length) + ' / 共 ' + matched.length + ' 条') : '显示 0 条';
      // 更新分页按钮
      $$('[data-filter-scope] [data-filter-info]', scope).forEach(function (el) {
        var wrap = el.closest('.pager');
        if (!wrap) return;
        var btns = $$('.pager-btns button', wrap);
        btns.forEach(function (b) { b.disabled = false; });
      });
      pagerBtns.forEach(function (b, idx) {
        // idx 0 = prev, last = next, 中间为页码
      });
      var allPagerBtns = $$('.pager-btns button', scope);
      var numeric = allPagerBtns.filter(function (b) { return /^\d+$/.test(b.textContent.trim()); });
      numeric.forEach(function (b, i) {
        b.classList.toggle('is-active', i + 1 === state.page);
        b.textContent = String(i + 1);
        b.hidden = i + 1 > pages;
      });
      if (allPagerBtns.length) {
        allPagerBtns[0].disabled = state.page <= 1;
        allPagerBtns[allPagerBtns.length - 1].disabled = state.page >= pages;
      }
    }
    tabs.forEach(function (t) {
      t.addEventListener('click', function () {
        tabs.forEach(function (x) { x.classList.toggle('is-active', x === t); });
        state.module = t.getAttribute('data-mod-tab') || '';
        state.page = 1;
        apply();
      });
    });
    if (input) input.addEventListener('input', function () { state.page = 1; apply(); });
    $$('.pager-btns button', scope).forEach(function (btn, idx, all) {
      btn.addEventListener('click', function (e) {
        e.preventDefault();
        var txt = btn.textContent.trim();
        if (/^\d+$/.test(txt)) { state.page = parseInt(txt, 10); }
        else if (idx === 0) { state.page = Math.max(1, state.page - 1); }
        else if (idx === all.length - 1) { state.page += 1; }
        apply();
      });
    });
    apply();
  }

  function setupAnnoStarsInit() {
    // 初始 5 星中的前 4 颗点亮（与 PRD 质量评分示例一致）
    var stars = $$('.annotation .stars button');
    stars.forEach(function (s, i) { s.classList.toggle('on', i < 4); });
  }

  function setupTestDebugTabs() {
    // 通用 data-tab-btn 已支持；此处处理测试页发送消息后更新调试面板的 token 文案
  }

  /* ---------- 初始化 ---------- */
  function setupRoleForm() {
    var tabs = $('.mod-tabs');
    if (!tabs) return;
    document.addEventListener('click', function (e) {
      var op = e.target.closest('[data-modal-open="#modalRole"]');
      if (!op) return;
      window.setTimeout(function () {
        var ov = $('#modalRole');
        if (!ov) return;
        var head = $('#modalRole-title');
        var edit = op.hasAttribute('data-edit');
        if (head) head.textContent = edit ? '编辑角色' : '创建角色';
        var code = $('#roleCode', ov);
        if (code) {
          code.disabled = edit;
          if (!edit) code.value = '';
          var hint = code.closest('.field') ? code.closest('.field').querySelector('.hint') : null;
          if (hint) hint.textContent = edit ? '角色编码创建后不可修改，编辑时禁用' : '创建后不可修改；仅允许字母、数字、下划线与短横线';
        }
      }, 10);
    });
    document.addEventListener('click', function (e) {
      var op = e.target.closest('[data-modal-open="#modalPerm"]');
      if (!op) return;
      window.setTimeout(function () {
        var ov = $('#modalPerm');
        if (!ov) return;
        var head = $('#modalPerm-title');
        var edit = op.hasAttribute('data-edit');
        if (head) head.textContent = edit ? '编辑权限' : '创建权限';
        var code = $('#permCode', ov);
        if (code) {
          code.disabled = edit;
          if (!edit) code.value = '';
          var hint = code.closest('.field') ? code.closest('.field').querySelector('.hint') : null;
          if (hint) hint.textContent = edit ? '权限编码不允许修改' : '格式 模块:操作，创建后不可修改；新建权限记录不会自动保护任何接口';
        }
      }, 10);
    });
    document.addEventListener('click', function (e) {
      var op = e.target.closest('[data-modal-open="#modalAssignRoles"]');
      if (!op) return;
      window.setTimeout(function () {
        var ov = $('#modalAssignRoles');
        if (!ov) return;
        var roles = [];
        try { roles = JSON.parse(op.getAttribute('data-fill-roles') || '[]'); } catch (err) { roles = []; }
        $$('.role-opt input[type="checkbox"]', ov).forEach(function (cb) {
          cb.checked = roles.indexOf(cb.value) !== -1;
        });
      }, 10);
    });
  }

  function setupChartSeg() {
    // 数据统计子页面：segmented 切换仅更新当前范围按钮状态与 toast（由 setupSegmented 处理）
  }

  function init() {
    // 页面默认视角
    if (!document.body.getAttribute('data-view')) document.body.setAttribute('data-view', 'admin');
    setupViewSwitch();
    setupLogoutCleanup();
    setupSidebar();
    setupOverlays();
    setupTabs();
    setupTableFilters();
    setupActions();
    setupSegmented();
    setupGlobalSearch();
    setupLogin();
    setupProfileEdit();
    setupPasswordForm();
    setupKnowledgeTest();
    setupToolTest();
    setupPromptTest();
    setupAnnotation();
    setupAnnoStarsInit();
    setupMonitorSafe();
    setupPromptEdit();
    setupKnowledgeCreateRange();
    setupPermissionsFilter();
    setupRoleForm();
    setupChartSeg();

    // Agent 测试对话
    setupChat({
      form: '#agentChatForm', input: '#agentChatInput', body: '#agentChatBody', badge: 'AI', model: 'GPT-4o',
      reply: function (text) {
        if (/退款|订单|物流|发货/.test(text)) {
          return '我查到订单 <b>ORD20261218001</b> 已在 12 月 16 日支付，目前正在华东仓配货，预计 24 小时内发出。已为你备注加急，并同步给仓库。<div class="tool-call-inline">' + svgIcon('info') + '调用工具 <code>数据库查询</code> · 156 ms</div>';
        }
        if (/价格|套餐|费用/.test(text)) {
          return '辰光 Agent 平台提供标准版、专业版与企业版三档套餐。专业版支持 20 个 Agent 与 10 个知识库，企业版支持私有化部署与专属模型接入。你想了解哪一档？';
        }
        return '收到。我会结合产品知识库与当前会话上下文为你处理。你也可以继续追问，或点击右侧「推理链路」查看本次调用的完整步骤。<div class="tool-call-inline">' + svgIcon('info') + '检索 <code>产品文档知识库</code> · 命中 3 条 · 142 ms</div>';
      }
    });
    // 模型测试对话
    setupChat({
      form: '#modelChatForm', input: '#modelChatInput', body: '#modelChatBody', badge: 'M', model: 'GPT-4o',
      reply: '辰光 Agent 平台是一个企业级 AI Agent 全生命周期管理平台。它把模型接入、Prompt 工程、RAG 知识库、工具编排与版本治理放在同一个工作台里。团队可以用可视化配置完成从构建、测试到发布监控的完整闭环。'
    });
    // 工具调用测试 & Prompt 测试 & 监控
    setupToolTest();
    setupAgentMonitorRange();
  }

  function setupMonitorSafe() {
    // 兼容旧名
    setupAgentMonitorRange();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
