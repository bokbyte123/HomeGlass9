/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

export default function App() {
  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
      <div className="max-w-xl w-full rounded-2xl border border-slate-800 bg-slate-900/80 p-8 shadow-xl space-y-4">
        <div className="space-y-1">
          <h1 className="text-2xl font-semibold tracking-tight">Mini26Home (v0.1.0)</h1>
          <p className="text-sm text-slate-400">
            iOS 9.x Rootful Jailbreak Tweak (Theos / Logos, Objective-C, armv7)
          </p>
        </div>
        <p className="text-sm text-slate-300 leading-relaxed">
          Dự án tweak jailbreak cho iPad cũ chạy iOS 9 (iPad 2, iPad 3, iPad 4, iPad mini 1).
          Mã nguồn nằm trong <code>Tweak.xm</code>, <code>tweak/</code>, <code>prefs/</code>,
          <code>scripts/resize_icons.py</code> và <code>.github/workflows/build.yml</code>.
        </p>
        <div className="text-xs text-slate-400 border-t border-slate-800 pt-4">
          Icon pack credits: MacVerse &amp; pawxed (26Home-Icons).
        </div>
      </div>
    </main>
  );
}
