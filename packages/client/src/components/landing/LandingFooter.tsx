import { Link } from '@tanstack/react-router'
import { SECTION, anchor } from '@/components/landing/sections'

/**
 * Trois colonnes, et chaque lien mène exactement là où son étiquette le
 * promet.
 *
 * La première version avait quatre colonnes et quatorze liens — « Reels »,
 * « Đã lưu », « Trò chơi » — qui tombaient tous soit sur la grille des outils,
 * soit sur l'inscription. Un pied de page qui promet des pages qui n'existent
 * pas se fait attraper au premier clic, et c'est la confiance qu'on vient
 * justement de passer une page entière à construire.
 *
 * Le reste porte la seule chose qui n'est pas négociable ici : l'attribution.
 * L'anglais vient du Wiktionnaire vietnamien, la phonétique et les fréquences
 * du français viennent de Lexique, les deux sous CC BY-SA : une page qui les
 * sert sans le dire s'approprie un travail collectif. Le français, lui, est
 * écrit avec Claude, et ça se dit aussi. La liste complète est dans
 * THIRD_PARTY_NOTICES.md.
 */

const READ_MORE = [
  { id: SECTION.tools, label: 'Bảy công cụ' },
  { id: SECTION.noAi, label: 'AI nằm ở đâu' },
  { id: SECTION.source, label: 'Nguồn dữ liệu' },
  { id: SECTION.typography, label: 'Hai mặt chữ' },
  { id: SECTION.checklist, label: 'Nó làm được gì' },
]

const EXTERNAL = [
  { href: 'https://vi.wiktionary.org', label: 'Wiktionary tiếng Việt' },
  { href: 'http://www.lexique.org', label: 'Lexique 3.83' },
  {
    href: 'https://creativecommons.org/licenses/by-sa/4.0/deed.vi',
    label: 'Giấy phép CC BY-SA 4.0',
  },
  {
    href: 'https://github.com/quanghuynt14/reindoo/blob/main/THIRD_PARTY_NOTICES.md',
    label: 'Toàn bộ nguồn và giấy phép',
  },
]

const LINK_CLASS = 'text-sm text-muted-foreground transition-colors hover:text-foreground'

export function LandingFooter() {
  return (
    <footer className="border-t bg-muted/30">
      <div className="mx-auto max-w-6xl px-4 py-16 sm:px-6">
        <div className="grid grid-cols-2 gap-8 md:grid-cols-3">
          <div>
            <h2 className="mb-3 text-sm font-semibold">Đọc thêm</h2>
            <ul className="space-y-2">
              {READ_MORE.map((item) => (
                <li key={item.id}>
                  <a href={anchor(item.id)} className={LINK_CLASS}>
                    {item.label}
                  </a>
                </li>
              ))}
            </ul>
          </div>

          <div>
            <h2 className="mb-3 text-sm font-semibold">Bắt đầu</h2>
            <ul className="space-y-2">
              <li>
                <Link to="/signup" className={LINK_CLASS}>
                  Tạo tài khoản
                </Link>
              </li>
              <li>
                <Link to="/login" className={LINK_CLASS}>
                  Đăng nhập
                </Link>
              </li>
            </ul>
          </div>

          <div>
            <h2 className="mb-3 text-sm font-semibold">Nguồn</h2>
            <ul className="space-y-2">
              {EXTERNAL.map((item) => (
                <li key={item.href}>
                  <a
                    href={item.href}
                    target="_blank"
                    rel="noreferrer noopener"
                    className={LINK_CLASS}
                  >
                    {item.label}
                  </a>
                </li>
              ))}
            </ul>
          </div>
        </div>

        <div className="mt-12 space-y-3 border-t pt-8 text-sm text-muted-foreground">
          <p>
            Mục từ tiếng Anh lấy từ Wiktionary tiếng Việt và dẫn ngược về bài gốc. Mục từ
            tiếng Pháp do Reindoo soạn cùng Claude; phiên âm và tần suất của chúng dựa trên
            Lexique 3.83 (Boris New và Christophe Pallier). Wiktionary và Lexique dùng theo
            giấy phép CC BY-SA 4.0.
          </p>
          <p>
            <span className="font-semibold text-foreground">Reindoo</span> — một cuốn từ điển,
            không phải một trợ lý.
          </p>
        </div>
      </div>
    </footer>
  )
}
