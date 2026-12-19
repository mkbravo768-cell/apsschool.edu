# PakSoft Educators Web Provider / APS Oghi

## Pages
- `provider.html`: PakSoft Educators Web Provider public landing page (separate from APS Oghi).
- `index.html`: APS Oghi public school website; intentionally preserved as the existing school homepage.
- `homework.html`: browser-local homework portal.
- `learning.html`: free static learning activities: small English/Urdu word list, vocabulary, addition quiz and general knowledge.
- `schools.html`: earlier PakSoft School Platform information and WhatsApp enquiry preview.
- `posts.html`: school posts/photo feed preview with create, edit, delete, likes and comments.

## Tenant-isolated backend foundation
- `supabase/migrations/001_school_social.sql`: initial tenant-isolated schema and Row Level Security policies for schools, school-admin/teacher memberships, posts, comments, likes and private school photo storage. Parent/student login roles are intentionally excluded; homework is designed for public read-only access.
- `supabase/migrations/002_provider_subscriptions.sql`: provider-side school applications, owner-managed subscriptions, editable monthly/yearly prices, APS lifetime-free policy defaults and owner audit-log foundation. Public applications do not automatically create school accounts.
- `supabase/migrations/003_homework_and_academics.sql`: school classes, subjects, teacher-to-class/subject assignments, and homework. Public visitors can read published homework without parent/student accounts; teachers can write only for assigned classes and subjects.
- `supabase/migrations/004_rls_helper_grants.sql`: allows anonymous public pages to safely evaluate the Row Level Security helper functions used by public read policies.
- Apply this migration only to a fresh/test Supabase project first, then verify policies with separate school accounts before any live student data is used.
- Supabase Auth users must be created before membership rows. Platform administrator records must be provisioned securely by a trusted server/operator; never let an ordinary browser user insert themselves into `platform_admins`.
- School images are private and must be served with authenticated access or short-lived signed URLs. Do not make the bucket public.

## Current limitations
The website pages remain static previews. The posts page uses browser localStorage and is not yet connected to the SQL backend; it is not a shared multi-device service. The SQL migration is a backend foundation, not a deployed service and has not yet been executed against a Supabase project or security-tested. The school enquiry page prepares a WhatsApp message; it does not create an account. The small bilingual dictionary is not a full sentence translator. Do not use these pages for confidential student records or fee collection.

## Production SaaS work required before selling subscriptions
1. Create and configure a Supabase project; keep the service-role key server-side only.
2. Apply migrations `001` through `004` in order on a fresh/test Supabase project and test tenant isolation using at least two separate schools and roles.
3. Build secure sign-in, invitation/onboarding and password reset for platform owner, school admin and teachers only. Parents/students do not get accounts; their homework view is public and read-only.
4. Add server-side validation, rate limits, audit logs, backups, restore and data export.
5. Add owner-approved school onboarding, slugs/subdomains/custom domains, branding and academic setup. Verify APS Oghi's existing tenant before marking it lifetime-free; never duplicate or overwrite its existing website/data.
6. Connect shared homework, announcements, assignments, submissions and parent/student views.
7. Connect the school post/photo feed; add moderation, reporting, comment controls, rate-limited likes and guardian consent.
8. Add subscription plans, invoices and payment verification; integrate providers only with approved merchant access.
9. Add privacy notice, data retention/deletion, child-safety controls and security testing. Add tested automatic backups and restore drills before production use.
10. Add full sentence translation through a vetted translation API or self-hosted model, with machine-translation labels and teacher review.
11. Automated tests, mobile/browser testing, deployment and monitoring.

## Safety
These static pages are learning/demo tools, not a production student information system. Never put administrator passwords or API secrets in browser JavaScript. Avoid publishing identifiable student information or photos without appropriate school/guardian permission.

## Business model and tenant rules
- Provider brand: PakSoft Educators Web. The provider owner dashboard is separate from every school dashboard.
- Default list prices: PKR 1,000 monthly and PKR 12,000 yearly; owner-editable. Existing approved subscription amounts remain historical records.
- APS Oghi is the provider's own school tenant and is intended to remain lifetime-free and separate from paying schools. Its existing website and data must be backed up and verified before any migration or tenant linking.
- No parent/student accounts. Teachers and school admins have accounts; homework is publicly viewable by school/class/subject without login.
- The SQL files are not yet deployed or security-tested. Do not collect real student data or sell subscriptions until the backend, auth, RLS policies, backups, restore and tenant-isolation tests are complete.


## Provider homepage routing note
`provider.html` is the new provider landing page. The existing `index.html` remains APS Oghi so its current school address and content are not overwritten. Before changing the public root URL to the provider homepage, configure a separate APS Oghi address (such as a school subdomain or its existing custom domain) and verify that its website and assets work there. Do not redirect or migrate APS Oghi until its address, backup and deployment have been verified. The provider registration and sign-in sections are informational placeholders until secure authentication and owner approval workflows are implemented.
