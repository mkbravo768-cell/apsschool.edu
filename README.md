# APS Oghi / PakSoft School Platform

## Pages
- `index.html`: APS Oghi public school website.
- `homework.html`: browser-local homework portal.
- `learning.html`: free static learning activities: small English/Urdu word list, vocabulary, addition quiz and general knowledge.
- `schools.html`: PakSoft School Platform information and WhatsApp enquiry preview.
- `posts.html`: school posts/photo feed preview with create, edit, delete, likes and comments.

## Posts feature preview
The post feed separates demo content by the school name in the current browser. It supports text posts, optional photos, editing, deleting, likes and comments. This is localStorage-only: it is not shared across devices, does not verify school identity, and does not enforce permissions. Likes/comments are not authenticated and are not suitable for public production use.

## Current limitations
This is currently a static HTML/CSS/JavaScript project. Browser localStorage is device/browser-specific, not a shared school database. The school enquiry page prepares a WhatsApp message; it does not create an account. The small bilingual dictionary is not a full sentence translator. Do not use these pages for confidential student records or fee collection.

## Production SaaS work required before selling subscriptions
1. Backend API and managed database with strict tenant isolation.
2. Secure authentication, password reset and role-based permissions for platform owner, school admin, teacher, parent and student.
3. Server-side validation, rate limits, audit logs, backups, restore and data export.
4. School onboarding, subdomains/custom domains, branding and school-specific academic setup.
5. Shared homework, announcements, assignments, submissions and parent/student views.
6. School post and photo management with tenant-scoped permissions, safe image storage, moderation, reporting, comment controls and rate-limited likes.
7. Subscription plans, invoices, payment verification and grace-period rules; integrate payment providers only with approved merchant access.
8. Privacy notice, guardian consent, data retention/deletion, child-safety controls and security testing.
9. Full sentence translation through a vetted translation API or self-hosted model, with machine-translation labels and teacher review.
10. Automated tests, mobile/browser testing, deployment and monitoring.

## Safety
These static pages are learning/demo tools, not a production student information system. Never put administrator passwords or API secrets in browser JavaScript. Avoid publishing identifiable student information or photos without appropriate school/guardian permission.
