# موقع تحميل تطبيق ولي الأمر على Railway (خدمة منفصلة عن لوحة الإدارة).
# خدمة alrahman-app تنشر تلقائياً من الريبو (main، المجلد /download_site).
# نسخة جديدة: بدّل downloads/alrahman-parent.apk وحدّث SITE في index.html ثم ارفع.
FROM nginx:1.27-alpine

ENV PORT=8080

# صورة nginx الرسمية تطبّق envsubst على ملفات templates عند التشغيل.
COPY default.conf.template /etc/nginx/templates/default.conf.template
COPY index.html /usr/share/nginx/html/index.html
COPY assets/ /usr/share/nginx/html/assets/
COPY downloads/ /usr/share/nginx/html/downloads/

EXPOSE 8080
