# AI LÀ KẺ GIẢ MẠO? — Admin web

M17 source implementation. **Chưa build/test/deploy hoặc apply migration.**
Chi tiết RBAC, provisioning, APIs và limitations: [M17 runbook](../../docs/m17-administration-live-operations.md).

Vue3/Vite/TypeScript/Pinia/Router + Supabase JS; dữ liệu thật qua RPC, không mock.
Node22.12+ LTS khuyến nghị (Vite7), npm lockfile được quản lý. Không service-role.

## Local development — sau khi được phép mở validation

```sh
cd apps/admin-web
npm ci --ignore-scripts
cp .env.example .env.local
npm run dev
```

Điền duy nhất public URL/key của môi trường local/staging được duyệt:

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_PUBLISHABLE_KEY`: publishable key hoặc legacy anon JWT; build config
  từ chối secret key / JWT role khác anon. Mọi VITE_* có thể nằm trong browser bundle:
  tuyệt đối không đưa DB password, service-role, OAuth client secret, webhook secret.

.env/.env.*/*.local bị ignore, .env.example chỉ placeholders. Dev bind127.0.0.1.
Không có signup/anonymous admin. Cần trusted provisioning non-anonymous Owner và MFA
TOTP trước khi gọi privileged RPC. Không tạo production account để phát triển.
`sessionStorage` riêng admin; đóng tab mất local persistence. No credential logging.

Backend yêu cầu toàn bộ migration M12–M16 và3migration M17 theo thứ tự. Không tự apply
khi npm install/dev. M14 coordinated upgrade + M17 purchase RPC3args bắt buộc.

Lệnh đã chuẩn bị nhưng **chưa chạy**:

```sh
npm test
npm run build
```

Build bao gồm vue-tsc; tests dùng Vitest. Formatting: `npm run format`.
Deployment/HTTPS/security headers/CSP/hosting config/recovery runbook và M20 acceptance
chưa thực hiện. Không export dữ liệu CSV/report/audit chứa PII; CSV import content
chỉ preview/validate rồi explicit apply. Không v-html hoặc arbitrary asset URLs.
