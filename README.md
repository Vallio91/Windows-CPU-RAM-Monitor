# Windows CPU & RAM Monitor

<p align="center">
  <img src="screenshots/cpu-ram-preview.png" alt="CPU and RAM Monitor" width="96">
</p>

<div dir="rtl" align="right">

## معرفی پروژه

ابزار سبک نمایش لحظه‌ای درصد مصرف پردازنده و حافظه RAM در کنار ساعت ویندوز، ساخته‌شده با PowerShell و Windows Forms.

### امکانات

- پردازنده با رنگ قرمز و حافظه RAM با رنگ آبی، همراه با پس‌زمینه شفاف
- به‌روزرسانی هر ۲ ثانیه و اجرای خودکار هنگام ورود به ویندوز
- بدون نیاز به نصب نرم‌افزار جانبی یا دسترسی Administrator در حالت معمول
- ادامه فعالیت پس از بستن CMD و امکان حذف آسان

### نصب و حذف

برای ارتقا از نسخه اولیه، ابتدا فایل حذف همان نسخه را اجرا کنید.

1. فایل ZIP را استخراج و نسخه قبلی مانیتور را ببندید.
2. فایل `CPU-RAM-Install.bat` را در کنار `CPU-RAM-Tray-V5.ps1` اجرا کنید و پس از بررسی و تأیید مجوز، `Y` بزنید.
3. برای توقف موقت، روی آیکون راست‌کلیک و Exit را انتخاب کنید. برای حذف برنامه و اجرای خودکار، `CPU-RAM-Uninstall.bat` را اجرا کنید.

**پیش‌نیاز:** Windows 10 و Windows PowerShell 5.1. اجرای برنامه در سیستم‌های سازمانی باید مطابق سیاست امنیتی سازمان باشد. اسکریپت‌ها امضای دیجیتال ندارند. نمایش زنده به پردازش فعال PowerShell نیاز دارد و محل آیکون‌ها توسط ویندوز تعیین می‌شود.

</div>

---

## Overview

A lightweight Windows system tray utility that displays live CPU and RAM usage beside the taskbar clock, built with PowerShell and Windows Forms.

### Features

- Red CPU and blue RAM indicators with transparent backgrounds
- Updates every 2 seconds and launches automatically at Windows sign-in
- No third-party dependencies or administrator privileges normally required
- Continues running after CMD closes; easy uninstallation

### Install & uninstall

If upgrading from the initial version, run its original uninstaller first.

1. Extract the ZIP and exit any previous monitor instance.
2. Run `CPU-RAM-Install.bat` alongside `CPU-RAM-Tray-V5.ps1`. Press `Y` after reviewing the script and confirming authorization.
3. Right-click a tray icon and select Exit to stop temporarily. Run `CPU-RAM-Uninstall.bat` to remove the installed monitor and its Startup shortcut.

**Requirements:** Windows 10 and Windows PowerShell 5.1. Follow organizational security policies on managed devices. Scripts are unsigned. Live monitoring requires an active PowerShell process; Windows controls tray icon placement.

