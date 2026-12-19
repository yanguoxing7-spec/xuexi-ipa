// 学习强国网页版 - 自动刷课注入脚本
// 由原生 Swift 引擎调用, 只负责: 找卡片 / 点卡片 / 滚动 / 浮层提示
(function () {
  "use strict";
  if (window.__brushHelpers) return;

  // 卡片选择器(按 www.xuexi.cn 实际页面结构调整)
  var SELECTORS = [
    "a[href*='article']",
    "a[href*='detail']",
    ".text-card a",
    ".video-item a",
    ".item a",
    "a[href*='/g/']",
    "a[href*='/v/']",
  ];

  function collect() {
    var out = [];
    SELECTORS.forEach(function (s) {
      try {
        document.querySelectorAll(s).forEach(function (a) {
          var t = (a.innerText || a.textContent || "").trim();
          if (t.length > 8 && out.indexOf(a) === -1) out.push(a);
        });
      } catch (e) {}
    });
    return out;
  }

  function toast(m) {
    var el = document.getElementById("__brushToast");
    if (!el) {
      el = document.createElement("div");
      el.id = "__brushToast";
      el.style.cssText =
        "position:fixed;top:10px;left:50%;transform:translateX(-50%);" +
        "background:rgba(0,0,0,.78);color:#fff;padding:8px 14px;border-radius:8px;" +
        "font-size:14px;z-index:2147483647;max-width:90%;";
      document.body.appendChild(el);
    }
    el.textContent = m;
  }

  window.__brushHelpers = {
    // 返回当前列表里的卡片数量
    count: function () { return collect().length; },

    // 点击第 idx 张卡片, 返回其标题(前30字)
    click: function (idx) {
      var list = collect();
      var a = list[idx];
      if (!a) { return null; }
      a.scrollIntoView({ block: "center" });
      a.click();
      return (a.innerText || a.textContent || "").trim().slice(0, 30);
    },

    // 向下滚动一屏
    scroll: function () {
      window.scrollBy(0, Math.round(window.innerHeight * 0.7));
    },

    // 页面浮层提示
    toast: toast,
  };
})();
