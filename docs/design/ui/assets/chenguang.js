/* 辰光 Agent 平台 · 原型交互脚本（无依赖） */
(function () {
  'use strict';

  /* —— 侧边栏折叠 —— */
  var toggle = document.getElementById('sideToggle');
  var app = document.querySelector('.app');
  if (toggle && app) {
    toggle.addEventListener('click', function () {
      app.classList.toggle('collapsed');
    });
  }

  /* —— 导航高亮：根据 body[data-page] 标记 active —— */
  var page = document.body.getAttribute('data-page');
  if (page) {
    document.querySelectorAll('[data-nav]').forEach(function (el) {
      if (el.getAttribute('data-nav') === page) {
        el.classList.add('active');
        var sub = el.closest('.side-sub');
        if (sub) {
          var parent = sub.previousElementSibling;
          if (parent) parent.classList.add('active');
        }
      }
    });
  }

  /* —— 用户菜单下拉 —— */
  var chip = document.getElementById('userChip');
  var menu = document.getElementById('userMenu');
  if (chip && menu) {
    chip.addEventListener('click', function (e) {
      e.stopPropagation();
      menu.classList.toggle('hidden');
    });
    document.addEventListener('click', function () {
      menu.classList.add('hidden');
    });
  }

  /* —— 筛选 / 更多下拉（data-drop 触发） —— */
  document.querySelectorAll('[data-drop]').forEach(function (btn) {
    var target = document.getElementById(btn.getAttribute('data-drop'));
    if (!target) return;
    btn.addEventListener('click', function (e) {
      e.stopPropagation();
      document.querySelectorAll('.menu').forEach(function (m) { m.classList.add('hidden'); });
      target.classList.toggle('hidden');
    });
  });
  document.addEventListener('click', function () {
    document.querySelectorAll('.menu').forEach(function (m) { m.classList.add('hidden'); });
  });

  /* —— Tabs（data-tabs 容器内切换） —— */
  document.querySelectorAll('[data-tabs]').forEach(function (wrap) {
    var tabs = wrap.querySelectorAll('.tab');
    tabs.forEach(function (tab) {
      tab.addEventListener('click', function () {
        tabs.forEach(function (t) { t.classList.remove('active'); });
        tab.classList.add('active');
        wrap.querySelectorAll('[data-tab-panel]').forEach(function (p) {
          p.classList.add('hidden');
        });
        var panel = document.getElementById(tab.getAttribute('data-tab'));
        if (panel) panel.classList.remove('hidden');
      });
    });
  });

  /* —— Modal —— */
  window.openModal = function (id) {
    var m = document.getElementById(id);
    if (m) m.classList.add('open');
  };
  window.closeModal = function (id) {
    var m = document.getElementById(id);
    if (m) m.classList.remove('open');
  };
  document.querySelectorAll('[data-close]').forEach(function (el) {
    el.addEventListener('click', function () {
      var m = el.closest('.modal-mask');
      if (m) m.classList.remove('open');
    });
  });
  document.querySelectorAll('.modal-mask').forEach(function (m) {
    m.addEventListener('click', function (e) {
      if (e.target === m) m.classList.remove('open');
    });
  });

  /* —— Toast —— */
  var toastTimer;
  window.toast = function (msg) {
    var t = document.getElementById('toast');
    if (!t) return;
    t.textContent = msg;
    t.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { t.classList.remove('show'); }, 2200);
  };

  /* —— 演示操作按钮：点击弹 Toast —— */
  document.querySelectorAll('[data-demo]').forEach(function (el) {
    el.addEventListener('click', function (e) {
      e.preventDefault();
      var msg = el.getAttribute('data-demo') || '操作已执行（原型演示）';
      window.toast(msg);
    });
  });

  /* —— 侧边栏链接点击（原型演示提示，除页面跳转外） —— */
  document.querySelectorAll('a[data-demo-link]').forEach(function (el) {
    el.addEventListener('click', function (e) {
      e.preventDefault();
      window.toast('原型未提供该页面');
    });
  });
})();
