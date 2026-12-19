# APS Oghi / PakSoft School Platform

## Pages
- `index.html`: APS Oghi public school website.
- `homework.html`: browser-local homework portal.
- `learning.html`: free static learning activities: small English/Urdu word list, vocabulary, addition quiz and general knowledge.
- `schools.html`: PakSoft School Platform information and WhatsApp enquiry preview.
- `posts.html`: school posts/photo feed preview with create, edit, delete, likes and comments.

## Tenant-isolated backend foundation
- `supabase/migrations/001_school_social.sql`: initial Supabase schema and Row Level Security policies for schools, memberships, platform administrators, posts, comments, likes and private school photo storage.
- Apply this migration only to a fresh/test Supabase project first, then verify policies with separate school accounts before any live student data is used.
- Supabase Auth users must be created before membership rows. Platform administrator records must be provisioned securely by a trusted server/operator; never let an ordinary browser user insert themselves into `platform_admins`.
- School images are private and must be served with authenticated access or short-lived signed URLs. Do not make the bucket public.

## Current limitations
The website pages remain static previews. The posts page uses browser localStorage and is not yet connected to the SQL backend; it is not a shared multi-device service. The SQL migration is a backend foundation, not a deployed service and has not yet been executed against a Supabase project or security-tested. The school enquiry page prepares a WhatsApp message; it does not create an account. The small bilingual dictionary is not a full sentence translator. Do not use these pages for confidential student records or fee collection.

## Production SaaS work required before selling subscriptions
1. Create and configure a Supabase project; keep the service-role key server-side only.
2. Apply the SQL migration and test tenant isolation using at least two separate schools and roles.
3. Build secure sign-in, invitation/onboarding, password reset and role-based dashboards for platform owner, school admin, teacher, parent and student.
4. Add server-side validation, rate limits, audit logs, backups, restore and data export.
5. Add school onboarding, slugs/subdomains/custom domains, branding and academic setup.
6. Connect shared homework, announcements, assignments, submissions and parent/student views.
7. Connect the school post/photo feed; add moderation, reporting, comment controls, rate-limited likes and guardian consent.
8. Add subscription plans, invoices and payment verification; integrate providers only with approved merchant access.
9. Add privacy notice, data retention/deletion, child-safety controls and security testing.
10. Add full sentence translation through a vetted translation API or self-hosted model, with machine-translation labels and teacher review.
11. Automated tests, mobile/browser testing, deployment and monitoring.

## Safety
These static pages are learning/demo tools, not a production student information system. Never put administrator passwords or API secrets in browser JavaScript. Avoid publishing identifiable student information or photos without appropriate school/guardian permission.
