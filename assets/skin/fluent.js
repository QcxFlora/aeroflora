/* Aeroflora 渲染层：动态角色标注
 *
 * 目的：让上游新增的任何元素都能被"翻译"成 Fluent 组件，而不是留一块裸样式。
 * 手段：按元素语义（标签 / ARIA 角色 / 少量稳定类名）打 data-fl 标签，CSS 只认这个标签。
 * 约束：只加属性，不改结构、不删节点、不移动节点；失败只降级为"未标注"，由基础层兜底。
 */
(function () {
  'use strict';
  if (window.__aerofloraSkin) return;
  window.__aerofloraSkin = true;

  var RULES = [
    // [选择器, 角色]  顺序即优先级：先匹配到的赢
    // 只认语义，不认酒馆的内部类名：类名一改，最多少标一个角色，不会把版面弄坏。
    ['dialog, [role="dialog"], [role="alertdialog"]', 'popup'],
    ['[role="menu"], [role="listbox"], [role="tooltip"]', 'menu'],
    ['input[type="checkbox"][role="switch"]', 'toggle'],
    ['input[type="range"]', 'slider'],
    ['button, [role="button"]', 'button'],
    ['input[type="checkbox"], input[type="radio"]', 'check'],
    ['select, textarea, [contenteditable="true"]', 'input'],
    ['[role="menuitem"], [role="option"], [role="tab"]', 'row'],
    ['[role="alert"]', 'infobar'],
    ['img.avatar, .avatar img', 'avatar']
  ];

  var HINT_ATTR = 'data-fl';
  var SCANNED = 'data-fl-scanned';

  function roleOf(el) {
    for (var i = 0; i < RULES.length; i++) {
      try {
        if (el.matches && el.matches(RULES[i][0])) return RULES[i][1];
      } catch (e) {
        // 选择器在旧 WebView 上不支持时跳过该条，不影响其它规则（不中断标注）
        console.warn('[aeroflora] 规则无法匹配：', RULES[i][0], e.message);
      }
    }
    return null;
  }

  function tag(el) {
    if (el.nodeType !== 1) return;
    if (el.hasAttribute(SCANNED)) return;
    el.setAttribute(SCANNED, '');

    // 已经有角色（上游或上次注入）就不覆盖，避免反复改写
    if (!el.hasAttribute(HINT_ATTR)) {
      var role = roleOf(el);
      if (role) el.setAttribute(HINT_ATTR, role);
    }

    // 交互元素补上可聚焦语义：键盘用户理应能用
    if (el.getAttribute(HINT_ATTR) === 'button' && !el.hasAttribute('tabindex')
        && el.tagName !== 'BUTTON' && el.tagName !== 'INPUT') {
      el.setAttribute('tabindex', '0');
    }
  }

  function scan(root) {
    if (!root) return;
    if (root.nodeType === 1) tag(root);
    var list = root.querySelectorAll ? root.querySelectorAll('*') : [];
    for (var i = 0; i < list.length; i++) tag(list[i]);
  }

  function schedule(nodes) {
    pending = pending.concat(nodes);
    if (scheduled) return;
    scheduled = true;
    // 用 rAF 合并多次变更，避免上游频繁刷新时抖动
    (window.requestAnimationFrame || setTimeout)(function () {
      var batch = pending;
      pending = [];
      scheduled = false;
      for (var i = 0; i < batch.length; i++) scan(batch[i]);
    }, 16);
  }

  var pending = [];
  var scheduled = false;

  function boot() {
    scan(document.documentElement);

    var observer = new MutationObserver(function (records) {
      var added = [];
      for (var i = 0; i < records.length; i++) {
        var r = records[i];
        if (r.type === 'childList' && r.addedNodes.length) {
          for (var j = 0; j < r.addedNodes.length; j++) {
            if (r.addedNodes[j].nodeType === 1) added.push(r.addedNodes[j]);
          }
        } else if (r.type === 'attributes' && r.target.nodeType === 1) {
          // 上游改了 class/role（例如菜单展开），重新判定一次
          r.target.removeAttribute(SCANNED);
          added.push(r.target);
        }
      }
      if (added.length) schedule(added);
    });

    observer.observe(document.documentElement, {
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ['class', 'role', 'aria-selected', 'open']
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot, { once: true });
  } else {
    boot();
  }
})();
