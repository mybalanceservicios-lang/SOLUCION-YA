// ---------- Íconos (Lucide, licencia ISC) ----------
// Se usan con <i data-ic="nombre"></i>: se reemplazan solos por el SVG.
const ICONS = {
"chart-column": "<path d=\"M3 3v16a2 2 0 0 0 2 2h16\" /> <path d=\"M18 17V9\" /> <path d=\"M13 17V5\" /> <path d=\"M8 17v-3\" />",
"chevron-up": "<path d=\"m18 15-6-6-6 6\" />",
"chevron-down": "<path d=\"m6 9 6 6 6-6\" />",
"clipboard-list": "<rect width=\"8\" height=\"4\" x=\"8\" y=\"2\" rx=\"1\" ry=\"1\" /> <path d=\"M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2\" /> <path d=\"M12 11h4\" /> <path d=\"M12 16h4\" /> <path d=\"M8 11h.01\" /> <path d=\"M8 16h.01\" />",
"ban": "<circle cx=\"12\" cy=\"12\" r=\"10\" /> <path d=\"M4.929 4.929 19.07 19.071\" />",
"file-text": "<path d=\"M6 22a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h8a2.4 2.4 0 0 1 1.704.706l3.588 3.588A2.4 2.4 0 0 1 20 8v12a2 2 0 0 1-2 2z\" /> <path d=\"M14 2v5a1 1 0 0 0 1 1h5\" /> <path d=\"M10 9H8\" /> <path d=\"M16 13H8\" /> <path d=\"M16 17H8\" />",
"receipt": "<path d=\"M12 17V7\" /> <path d=\"M16 8h-6a2 2 0 0 0 0 4h4a2 2 0 0 1 0 4H8\" /> <path d=\"M4 3a1 1 0 0 1 1-1 1.3 1.3 0 0 1 .7.2l.933.6a1.3 1.3 0 0 0 1.4 0l.934-.6a1.3 1.3 0 0 1 1.4 0l.933.6a1.3 1.3 0 0 0 1.4 0l.933-.6a1.3 1.3 0 0 1 1.4 0l.934.6a1.3 1.3 0 0 0 1.4 0l.933-.6A1.3 1.3 0 0 1 19 2a1 1 0 0 1 1 1v18a1 1 0 0 1-1 1 1.3 1.3 0 0 1-.7-.2l-.933-.6a1.3 1.3 0 0 0-1.4 0l-.934.6a1.3 1.3 0 0 1-1.4 0l-.933-.6a1.3 1.3 0 0 0-1.4 0l-.933.6a1.3 1.3 0 0 1-1.4 0l-.934-.6a1.3 1.3 0 0 0-1.4 0l-.933.6a1.3 1.3 0 0 1-.7.2 1 1 0 0 1-1-1z\" />",
"arrow-left": "<path d=\"m12 19-7-7 7-7\" /> <path d=\"M19 12H5\" />",
"ellipsis-vertical": "<circle cx=\"12\" cy=\"12\" r=\"1\" /> <circle cx=\"12\" cy=\"5\" r=\"1\" /> <circle cx=\"12\" cy=\"19\" r=\"1\" />",
"paperclip": "<path d=\"m16 6-8.414 8.586a2 2 0 0 0 2.829 2.829l8.414-8.586a4 4 0 1 0-5.657-5.657l-8.379 8.551a6 6 0 1 0 8.485 8.485l8.379-8.551\" />",
"copy": "<rect width=\"14\" height=\"14\" x=\"8\" y=\"8\" rx=\"2\" ry=\"2\" /> <path d=\"M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2\" />",
"wallet": "<path d=\"M19 7V4a1 1 0 0 0-1-1H5a2 2 0 0 0 0 4h15a1 1 0 0 1 1 1v4h-3a2 2 0 0 0 0 4h3a1 1 0 0 0 1-1v-2a1 1 0 0 0-1-1\" /> <path d=\"M3 5v14a2 2 0 0 0 2 2h15a1 1 0 0 0 1-1v-4\" />",
"users": "<path d=\"M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2\" /> <path d=\"M16 3.128a4 4 0 0 1 0 7.744\" /> <path d=\"M22 21v-2a4 4 0 0 0-3-3.87\" /> <circle cx=\"9\" cy=\"7\" r=\"4\" />",
"triangle-alert": "<path d=\"m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3\" /> <path d=\"M12 9v4\" /> <path d=\"M12 17h.01\" />",
"undo-2": "<path d=\"M9 14 4 9l5-5\" /> <path d=\"M4 9h10.5a5.5 5.5 0 0 1 5.5 5.5 5.5 5.5 0 0 1-5.5 5.5H11\" />",
"send": "<path d=\"M10.03 15.76a3 3 0 0 0-1.8-1.8l-5.71-2.08a1 1 0 0 1 .1-1.8l17-7a1 1 0 0 1 1.3 1.3l-7 17a1 1 0 0 1-1.86-.04z\" /> <path d=\"M20.7 3.3 9.34 14.66\" />",
"clock": "<circle cx=\"12\" cy=\"12\" r=\"10\" /> <path d=\"M12 6v6l4 2\" />",
"history": "<path d=\"M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8\" /> <path d=\"M3 3v5h5\" /> <path d=\"M12 7v5l4 2\" />",
"crown": "<path d=\"M11.562 3.266a.5.5 0 0 1 .876 0L15.39 8.87a1 1 0 0 0 1.516.294L21.183 5.5a.5.5 0 0 1 .798.519l-2.834 10.246a1 1 0 0 1-.956.734H5.81a1 1 0 0 1-.957-.734L2.02 6.02a.5.5 0 0 1 .798-.519l4.276 3.664a1 1 0 0 0 1.516-.294z\" /> <path d=\"M5 21h14\" />",
"medal": "<path d=\"M7.21 15 2.66 7.14a2 2 0 0 1 .13-2.2L4.4 2.8A2 2 0 0 1 6 2h12a2 2 0 0 1 1.6.8l1.6 2.14a2 2 0 0 1 .14 2.2L16.79 15\" /> <path d=\"M11 12 5.12 2.2\" /> <path d=\"m13 12 5.88-9.8\" /> <path d=\"M8 7h8\" /> <circle cx=\"12\" cy=\"17\" r=\"5\" /> <path d=\"M12 18v-2h-.5\" />",
"thumbs-up": "<path d=\"M15 5.88 14 10h5.83a2 2 0 0 1 1.92 2.56l-2.33 8A2 2 0 0 1 17.5 22H4a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2h2.76a2 2 0 0 0 1.79-1.11L12 2a3.13 3.13 0 0 1 3 3.88\" /> <path d=\"M7 10v12\" />",
"sprout": "<path d=\"M14 9.536V7a4 4 0 0 1 4-4h1.5a.5.5 0 0 1 .5.5V5a4 4 0 0 1-4 4 4 4 0 0 0-4 4c0 2 1 3 1 5a5 5 0 0 1-1 3\" /> <path d=\"M4 9a5 5 0 0 1 8 4 5 5 0 0 1-8-4\" /> <path d=\"M5 21h14\" />",
"landmark": "<path d=\"M10 18v-7\" /> <path d=\"M11.119 2.205a2 2 0 0 1 1.762 0l7.84 3.846A.5.5 0 0 1 20.5 7h-17a.5.5 0 0 1-.22-.949z\" /> <path d=\"M14 18v-7\" /> <path d=\"M18 18v-7\" /> <path d=\"M3 22h18\" /> <path d=\"M6 18v-7\" />",
"arrow-down-to-line": "<path d=\"M12 17V3\" /> <path d=\"m6 11 6 6 6-6\" /> <path d=\"M19 21H5\" />",
"circle-dollar-sign": "<circle cx=\"12\" cy=\"12\" r=\"10\" /> <path d=\"M16 8h-6a2 2 0 1 0 0 4h4a2 2 0 1 1 0 4H8\" /> <path d=\"M12 18V6\" />",
"award": "<path d=\"m15.477 12.89 1.515 8.526a.5.5 0 0 1-.81.47l-3.58-2.687a1 1 0 0 0-1.197 0l-3.586 2.686a.5.5 0 0 1-.81-.469l1.514-8.526\"/> <circle cx=\"12\" cy=\"8\" r=\"6\"/>",
"repeat": "<path d=\"m17 2 4 4-4 4\"/> <path d=\"M3 11v-1a4 4 0 0 1 4-4h14\"/> <path d=\"m7 22-4-4 4-4\"/> <path d=\"M21 13v1a4 4 0 0 1-4 4H3\"/>",
"message-square": "<path d=\"M22 17a2 2 0 0 1-2 2H6.828a2 2 0 0 0-1.414.586l-2.202 2.202A.71.71 0 0 1 2 21.286V5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2z\"/>",
"info": "<circle cx=\"12\" cy=\"12\" r=\"10\"/> <path d=\"M12 16v-4\"/> <path d=\"M12 8h.01\"/>",
"map-pin": "<path d=\"M20 10c0 4.993-5.539 10.193-7.399 11.799a1 1 0 0 1-1.202 0C9.539 20.193 4 14.993 4 10a8 8 0 0 1 16 0\"/> <circle cx=\"12\" cy=\"10\" r=\"3\"/>",
"briefcase": "<path d=\"M16 20V4a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16\"/> <rect width=\"20\" height=\"14\" x=\"2\" y=\"6\" rx=\"2\"/>",
"sparkles": "<path d=\"M11.017 2.814a1 1 0 0 1 1.966 0l1.051 5.558a2 2 0 0 0 1.594 1.594l5.558 1.051a1 1 0 0 1 0 1.966l-5.558 1.051a2 2 0 0 0-1.594 1.594l-1.051 5.558a1 1 0 0 1-1.966 0l-1.051-5.558a2 2 0 0 0-1.594-1.594l-5.558-1.051a1 1 0 0 1 0-1.966l5.558-1.051a2 2 0 0 0 1.594-1.594z\"/> <path d=\"M20 2v4\"/> <path d=\"M22 4h-4\"/> <circle cx=\"4\" cy=\"20\" r=\"2\"/>",
"id-card": "<path d=\"M13 19a4 4 0 0 0-8 0\"/> <path d=\"M16 10h2\"/> <path d=\"M16 14h2\"/> <circle cx=\"9\" cy=\"12\" r=\"3\"/> <rect x=\"2\" y=\"5\" width=\"20\" height=\"14\" rx=\"2\"/>",
"megaphone": "<path d=\"M11 6a13 13 0 0 0 8.4-2.8A1 1 0 0 1 21 4v12a1 1 0 0 1-1.6.8A13 13 0 0 0 11 14H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z\"/> <path d=\"M6 14a12 12 0 0 0 2.4 7.2 2 2 0 0 0 3.2-2.4A8 8 0 0 1 10 14\"/> <path d=\"M8 6v8\"/>",
"search": "<path d=\"m21 21-4.34-4.34\"/> <circle cx=\"11\" cy=\"11\" r=\"8\"/>",
"check": "<path d=\"M20 6 9 17l-5-5\"/>",
"siren": "<path d=\"M7 18v-6a5 5 0 1 1 10 0v6\"/> <path d=\"M5 21a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-1a2 2 0 0 0-2-2H7a2 2 0 0 0-2 2z\"/> <path d=\"M21 12h1\"/> <path d=\"M18.5 4.5 18 5\"/> <path d=\"M2 12h1\"/> <path d=\"M12 2v1\"/> <path d=\"m4.929 4.929.707.707\"/> <path d=\"M12 12v6\"/>",
"star": "<path d=\"M11.525 2.295a.53.53 0 0 1 .95 0l2.31 4.679a2.12 2.12 0 0 0 1.595 1.16l5.166.756a.53.53 0 0 1 .294.904l-3.736 3.638a2.12 2.12 0 0 0-.611 1.878l.882 5.14a.53.53 0 0 1-.771.56l-4.618-2.428a2.12 2.12 0 0 0-1.973 0L6.396 21.01a.53.53 0 0 1-.77-.56l.881-5.139a2.12 2.12 0 0 0-.611-1.879L2.16 9.795a.53.53 0 0 1 .294-.906l5.165-.755a2.12 2.12 0 0 0 1.597-1.16z\"/>",
"lock": "<rect width=\"18\" height=\"11\" x=\"3\" y=\"11\" rx=\"2\" ry=\"2\"/> <path d=\"M7 11V7a5 5 0 0 1 10 0v4\"/>",
"camera": "<path d=\"M13.997 4a2 2 0 0 1 1.76 1.05l.486.9A2 2 0 0 0 18.003 7H20a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2h1.997a2 2 0 0 0 1.759-1.048l.489-.904A2 2 0 0 1 10.004 4z\"/> <circle cx=\"12\" cy=\"13\" r=\"3\"/>",
"image-plus": "<path d=\"M16 5h6\"/> <path d=\"M19 2v6\"/> <path d=\"M21 11.5V19a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h7.5\"/> <path d=\"m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21\"/> <circle cx=\"9\" cy=\"9\" r=\"2\"/>",
"message-circle": "<path d=\"M2.992 16.342a2 2 0 0 1 .094 1.167l-1.065 3.29a1 1 0 0 0 1.236 1.168l3.413-.998a2 2 0 0 1 1.099.092 10 10 0 1 0-4.777-4.719\"/>",
"heart": "<path d=\"M2 9.5a5.5 5.5 0 0 1 9.591-3.676.56.56 0 0 0 .818 0A5.49 5.49 0 0 1 22 9.5c0 2.29-1.5 4-3 5.5l-5.492 5.313a2 2 0 0 1-3 .019L5 15c-1.5-1.5-3-3.2-3-5.5\"/>",
"user": "<path d=\"M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2\"/> <circle cx=\"12\" cy=\"7\" r=\"4\"/>",
"wrench": "<path d=\"M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.106-3.105c.32-.322.863-.22.983.218a6 6 0 0 1-8.259 7.057l-7.91 7.91a1 1 0 0 1-2.999-3l7.91-7.91a6 6 0 0 1 7.057-8.259c.438.12.54.662.219.984z\"/>",
"wifi-off": "<path d=\"M12 20h.01\"/> <path d=\"M8.5 16.429a5 5 0 0 1 7 0\"/> <path d=\"M5 12.859a10 10 0 0 1 5.17-2.69\"/> <path d=\"M19 12.859a10 10 0 0 0-2.007-1.523\"/> <path d=\"M2 8.82a15 15 0 0 1 4.177-2.643\"/> <path d=\"M22 8.82a15 15 0 0 0-11.288-3.764\"/> <path d=\"m2 2 20 20\"/>",
"hourglass": "<path d=\"M5 22h14\"/> <path d=\"M5 2h14\"/> <path d=\"M17 22v-4.172a2 2 0 0 0-.586-1.414L12 12l-4.414 4.414A2 2 0 0 0 7 17.828V22\"/> <path d=\"M7 2v4.172a2 2 0 0 0 .586 1.414L12 12l4.414-4.414A2 2 0 0 0 17 6.172V2\"/>",
"pencil": "<path d=\"M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.32a2 2 0 0 0 .83-.497z\"/> <path d=\"m15 5 4 4\"/>",
"share-2": "<circle cx=\"18\" cy=\"5\" r=\"3\"/> <circle cx=\"6\" cy=\"12\" r=\"3\"/> <circle cx=\"18\" cy=\"19\" r=\"3\"/> <line x1=\"8.59\" x2=\"15.42\" y1=\"13.51\" y2=\"17.49\"/> <line x1=\"15.41\" x2=\"8.59\" y1=\"6.51\" y2=\"10.49\"/>",
"images": "<path d=\"m22 11-1.296-1.296a2.4 2.4 0 0 0-3.408 0L11 16\"/> <path d=\"M4 8a2 2 0 0 0-2 2v10a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2\"/> <circle cx=\"13\" cy=\"7\" r=\"1\" fill=\"currentColor\"/> <rect x=\"8\" y=\"2\" width=\"14\" height=\"14\" rx=\"2\"/>",
"layers": "<path d=\"M12.83 2.18a2 2 0 0 0-1.66 0L2.6 6.08a1 1 0 0 0 0 1.83l8.58 3.91a2 2 0 0 0 1.66 0l8.58-3.9a1 1 0 0 0 0-1.83z\"/> <path d=\"M2 12a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 22 12\"/> <path d=\"M2 17a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 22 17\"/>",
"calendar": "<path d=\"M8 2v3\"/> <path d=\"M16 2v3\"/> <rect x=\"3\" y=\"3\" width=\"18\" height=\"18\" rx=\"2\"/> <path d=\"M3 9h18\"/>",
"circle-check": "<circle cx=\"12\" cy=\"12\" r=\"10\"/> <path d=\"m16 9-5.5 5.5L8 12\"/>",
"house": "<path d=\"M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8\"/> <path d=\"M3 10a2 2 0 0 1 .709-1.528l7-6a2 2 0 0 1 2.582 0l7 6A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z\"/>",
"mail": "<path d=\"m22 7-8.991 5.727a2 2 0 0 1-2.009 0L2 7\"/> <rect x=\"2\" y=\"4\" width=\"20\" height=\"16\" rx=\"2\"/>",
"rotate-ccw": "<path d=\"M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8\"/> <path d=\"M3 3v5h5\"/>",
"scan-face": "<path d=\"M3 7V5a2 2 0 0 1 2-2h2\"/> <path d=\"M17 3h2a2 2 0 0 1 2 2v2\"/> <path d=\"M21 17v2a2 2 0 0 1-2 2h-2\"/> <path d=\"M7 21H5a2 2 0 0 1-2-2v-2\"/> <path d=\"M8 14s1.5 2 4 2 4-2 4-2\"/> <path d=\"M9 9h.01\"/> <path d=\"M15 9h.01\"/>",
"lightbulb": "<path d=\"M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5\"/> <path d=\"M9 18h6\"/> <path d=\"M10 22h4\"/>",
"party-popper": "<path d=\"M10 2.015a3 3 0 0 1 .836 3.216\"/> <path d=\"M14.53 8.849c0-.798.37-1.596 1.755-1.596 1.126 0 1.855-.515 1.855-1.684C18.153 2.948 20.6 2 22 2\"/> <path d=\"M15 2h.01\"/> <path d=\"M21 16h.01\"/> <path d=\"M22 11.764a3 3 0 0 0-4.246.247\"/> <path d=\"M22 7h.01\"/> <path d=\"M3.828 15.828 8.13 20.13\"/> <path d=\"m5.46 11.462 7.001 7\"/> <path d=\"M6 3h.01\"/> <path d=\"M6.591 8.465a1 1 0 0 1 1.585-.249l7.595 7.454a1 1 0 0 1-.341 1.646l-12.134 4.68A1 1 0 0 1 2 20.713L6.54 8.579z\"/>",
"square-pen": "<path d=\"M12 3H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7\"/> <path d=\"M18.375 2.625a1 1 0 0 1 3 3l-9.013 9.014a2 2 0 0 1-.853.505l-2.873.84a.5.5 0 0 1-.62-.62l.84-2.873a2 2 0 0 1 .506-.852z\"/>",
"plus": "<path d=\"M5 12h14\"/> <path d=\"M12 5v14\"/>",
"smartphone": "<rect x=\"6\" y=\"2\" width=\"12\" height=\"20\" rx=\"2\" ry=\"2\"/> <path d=\"M12 18h.01\"/>",
"log-out": "<path d=\"m16 17 5-5-5-5\"/> <path d=\"M21 12H9\"/> <path d=\"M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4\"/>",
"share": "<path d=\"M12 2v13\"/> <path d=\"m16 6-4-4-4 4\"/> <path d=\"M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8\"/>",
"x": "<path d=\"M18 6 6 18\"/> <path d=\"m6 6 12 12\"/>",
"leaf": "<path d=\"M11 20a10 10 0 0 0 10-10 25.9 25.9 0 0 0-1.04-7.281 1 1 0 0 0-1.755-.325C15.833 5.5 13 5.5 9.8 6.1A7 7 0 0 0 11 20\"/> <path d=\"M2 21a5 5 0 0 1 2.911-4.544C7.613 15.212 8.351 15.24 11 13\"/>",
"bug": "<path d=\"M12 20v-9\"/> <path d=\"M14 7a4 4 0 0 1 4 4v3a6 6 0 0 1-12 0v-3a4 4 0 0 1 4-4z\"/> <path d=\"M14.12 3.88 16 2\"/> <path d=\"M21 21a4 4 0 0 0-3.81-4\"/> <path d=\"M21 5a4 4 0 0 1-3.55 3.97\"/> <path d=\"M22 13h-4\"/> <path d=\"M3 21a4 4 0 0 1 3.81-4\"/> <path d=\"M3 5a4 4 0 0 0 3.55 3.97\"/> <path d=\"M6 13H2\"/> <path d=\"m8 2 1.88 1.88\"/> <path d=\"M9 7.13V6a3 3 0 1 1 6 0v1.13\"/>",
"snowflake": "<path d=\"m10 20-1.25-2.5L6 18\"/> <path d=\"M10 4 8.75 6.5 6 6\"/> <path d=\"m14 20 1.25-2.5L18 18\"/> <path d=\"m14 4 1.25 2.5L18 6\"/> <path d=\"m17 21-3-6h-4\"/> <path d=\"m17 3-3 6 1.5 3\"/> <path d=\"M2 12h6.5L10 9\"/> <path d=\"m20 10-1.5 2 1.5 2\"/> <path d=\"M22 12h-6.5L14 15\"/> <path d=\"m4 10 1.5 2L4 14\"/> <path d=\"m7 21 3-6-1.5-3\"/> <path d=\"m7 3 3 6h4\"/>",
"zap": "<path d=\"M15.914 4a1.5 1.5 0 0 0-2.474-1.561l-9 9A1.5 1.5 0 0 0 5.5 14h4.002a.5.5 0 0 1 .471.666L8.086 20a1.5 1.5 0 0 0 2.475 1.56l9-9A1.5 1.5 0 0 0 18.5 10h-3.997a.5.5 0 0 1-.472-.667z\"/>",
"waves": "<path d=\"M2 12q2.5 2 5 0t5 0 5 0 5 0\"/> <path d=\"M2 19q2.5 2 5 0t5 0 5 0 5 0\"/> <path d=\"M2 5q2.5 2 5 0t5 0 5 0 5 0\"/>",
"droplet": "<path d=\"M12 22a7 7 0 0 0 7-7c0-2-1-3.9-3-5.5s-3.5-4-4-6.5c-.5 2.5-2 4.9-4 6.5S5 13 5 15a7 7 0 0 0 7 7\"/>",
"refrigerator": "<path d=\"M5 6a4 4 0 0 1 4-4h6a4 4 0 0 1 4 4v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2z\"/> <path d=\"M5 10h14\"/> <path d=\"M15 7v6\"/>",
"badge-check": "<path d=\"M3.85 8.62a4 4 0 0 1 4.78-4.77 4 4 0 0 1 6.74 0 4 4 0 0 1 4.78 4.78 4 4 0 0 1 0 6.74 4 4 0 0 1-4.77 4.78 4 4 0 0 1-6.75 0 4 4 0 0 1-4.78-4.77 4 4 0 0 1 0-6.76\"/> <path d=\"m16 9-5.5 5.5L8 12\"/>",
"shield-check": "<path d=\"M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z\"/> <path d=\"m9 12 2 2 4-4\"/>",
"bell": "<path d=\"M10.268 21a2 2 0 0 0 3.464 0\"/> <path d=\"M3.262 15.326A1 1 0 0 0 4 17h16a1 1 0 0 0 .74-1.673C19.41 13.956 18 12.499 18 8A6 6 0 0 0 6 8c0 4.499-1.411 5.956-2.738 7.326\"/>"
};
function ic(name, cls = "") {
  const body = ICONS[name];
  if (!body) return "";
  return `<svg class="i ${cls}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${body}</svg>`;
}
function hydrateIcons(root) {
  (root || document).querySelectorAll("i[data-ic]").forEach((el) => {
    el.outerHTML = ic(el.dataset.ic, el.className);
  });
}
new MutationObserver((muts) => {
  for (const m of muts) for (const n of m.addedNodes) {
    if (n.nodeType !== 1) continue;
    if (n.matches && n.matches("i[data-ic]")) hydrateIcons(n.parentNode);
    else if (n.querySelector && n.querySelector("i[data-ic]")) hydrateIcons(n);
  }
}).observe(document.documentElement, { childList: true, subtree: true });
document.addEventListener("DOMContentLoaded", () => hydrateIcons());

// Solución Ya: configuración y utilidades compartidas por todas las páginas de la app.
// La clave publicable es pública por diseño: la seguridad la dan las reglas (RLS) de la base.
const SUPABASE_URL = "https://snftrhdwvgkdasgyefkv.supabase.co";
const SUPABASE_KEY = "sb_publishable_xr34KcdS0nBbHhFzofEuhA_S7bouLlu";

const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY);

const TRADES = [
  { id: "aire-acondicionado", name: "Aire acondicionado", short: "Aire", icon: "snowflake" },
  { id: "electricista", name: "Electricista", short: "Electricista", icon: "zap" },
  { id: "piletero", name: "Piletero", short: "Piletero", icon: "waves" },
  { id: "plomero", name: "Plomero", short: "Plomero", icon: "droplet" },
  { id: "heladeras", name: "Técnico de heladeras", short: "Heladeras", icon: "refrigerator" },
  { id: "jardinero", name: "Jardinero / parquista", short: "Jardinero", icon: "leaf" },
  { id: "fumigacion", name: "Fumigación", short: "Fumigación", icon: "bug" }
];
const tradeById = (id) => TRADES.find((t) => t.id === id);

const ZONES = {
  "Zona Norte": ["Vicente López", "San Isidro", "Tigre", "San Fernando", "San Martín", "Escobar", "Pilar", "Malvinas Argentinas"],
  "CABA": ["CABA · Belgrano, Núñez, Saavedra", "CABA · Palermo, Colegiales, Chacarita", "CABA · Recoleta, Retiro, Centro",
    "CABA · Caballito, Almagro, Villa Crespo", "CABA · Devoto, Urquiza, Villa del Parque", "CABA · Flores, Floresta, Liniers",
    "CABA · Barracas, Boedo, Pompeya"]
};
function zoneOptions(selected) {
  return '<option value="">Elegí tu zona</option>' + Object.entries(ZONES).map(([g, list]) =>
    `<optgroup label="${g}">${list.map((z) => `<option${z === selected ? " selected" : ""}>${esc(z)}</option>`).join("")}</optgroup>`).join("");
}
const shortZone = (z) => (z || "").replace("CABA · ", "");

// ---------- Utilidades ----------
const $ = (sel, root = document) => root.querySelector(sel);
const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];
function esc(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}
function initials(name) {
  return (name || "").split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0].toUpperCase()).join("") || "?";
}
function avatarHtml(p, size = 42) {
  const inner = p && p.avatar_url ? `<img src="${esc(p.avatar_url)}" alt="" loading="lazy">` : esc(initials(p && p.full_name));
  const ver = p && p.verification_status === "approved" ? " verified" : "";
  return `<div class="av av-${size}${ver}"${ver ? ' title="Identidad verificada"' : ""}>${inner}</div>`;
}
function timeAgo(iso) {
  const s = Math.max(1, (Date.now() - new Date(iso)) / 1000);
  if (s < 60) return "recién";
  if (s < 3600) return `hace ${Math.floor(s / 60)} min`;
  if (s < 86400) return `hace ${Math.floor(s / 3600)} h`;
  if (s < 604800) return `hace ${Math.floor(s / 86400)} d`;
  return new Date(iso).toLocaleDateString("es-AR", { day: "numeric", month: "short" });
}
function money(n) {
  return n == null ? "" : "$ " + Number(n).toLocaleString("es-AR", { maximumFractionDigits: 0 });
}
// Presupuesto de una postulación: precio fijo o rango estimado
function quoteText(a) {
  if (!a) return "";
  if (a.quote_type === "visit") return money(a.initial_quote);
  return a.quote_type === "range" && a.quote_max ? `${money(a.initial_quote)} – ${money(a.quote_max)}` : money(a.initial_quote);
}
function quoteLabel(a) {
  if (!a) return "";
  if (a.quote_type === "visit") return a.visit_credited ? "<i data-ic=search></i> Visita (se descuenta)" : "<i data-ic=search></i> Visita de diagnóstico";
  return a.quote_type === "range" ? "Estimado" : "Precio fijo";
}

// Selector "¿Sabés qué necesitás?" al publicar un pedido
function kindPickerHtml() {
  return `<div class="f"><div class="f-label">¿Sabés qué hay que hacer?</div>
    <div class="kind-pick" role="radiogroup" aria-label="Tipo de pedido">
      <button type="button" class="kind" role="radio" data-kind="job" aria-checked="true">
        <span class="k-ic"><i data-ic=wrench></i></span><b>Sé lo que necesito</b><small>Ej: instalar un split, cambiar un disyuntor</small></button>
      <button type="button" class="kind diag" role="radio" data-kind="diag" aria-checked="false">
        <span class="k-ic"><i data-ic=search></i></span><b>Necesito un diagnóstico</b><small>Ej: "mi aire no enfría". Un profesional va, revisa y te dice qué tiene</small></button>
    </div>
    <p class="alert diag-info small" data-kind-info hidden><i data-ic=search></i> Los profesionales te ofrecen una <b>visita de diagnóstico a precio fijo</b>, que pagás por la app. Después te pasan el presupuesto del arreglo, y muchos te descuentan la visita si lo hacés con ellos.</p></div>`;
}
function bindKindPicker(root) {
  let diag = false;
  root.querySelectorAll("[data-kind]").forEach((b) => b.addEventListener("click", () => {
    diag = b.dataset.kind === "diag";
    root.querySelectorAll("[data-kind]").forEach((x) => x.setAttribute("aria-checked", String(x === b)));
    root.querySelector("[data-kind-info]").hidden = !diag;
  }));
  return () => diag;
}
function toast(msg, ms = 2800) {
  const t = document.createElement("div");
  t.className = "toast"; t.setAttribute("role", "status"); t.textContent = msg;
  document.body.appendChild(t);
  setTimeout(() => t.remove(), ms);
}
function friendlyError(err) {
  const m = (err && (err.message || err.error_description || String(err))) || "";
  if (/Invalid login credentials/i.test(m)) return "Email o contraseña incorrectos.";
  if (/Email not confirmed/i.test(m)) return "Todavía no confirmaste tu email. Revisá tu casilla (y la carpeta de spam).";
  if (/already registered|already been registered/i.test(m)) return "Ya hay una cuenta con ese email. Probá ingresar.";
  if (/private_contacts_dni_unique|duplicate key.*dni/i.test(m)) return "Ese DNI ya está registrado en otra cuenta.";
  if (/private_contacts_adult/i.test(m)) return "Tenés que ser mayor de 18 años.";
  if (/verifications_one_pending/i.test(m)) return "Ya tenés una verificación en revisión.";
  if (/verificada para postularte/i.test(m)) return "Necesitás tener la identidad verificada para postularte. Te avisamos cuando te aprobemos.";
  if (/rate limit|too many/i.test(m)) return "Demasiados intentos. Esperá unos minutos y probá de nuevo.";
  if (/Password should be/i.test(m)) return "La contraseña tiene que tener al menos 8 caracteres.";
  if (/Failed to fetch|NetworkError/i.test(m)) return "No hay conexión. Revisá tu internet y probá de nuevo.";
  // Los avisos de las reglas de la base (raise exception) ya están escritos para el usuario
  if (err && err.code === "P0001" && m && m.length < 200) return m;
  if (/row-level security|permission denied/i.test(m)) return "No tenés permiso para hacer eso.";
  return "Algo salió mal. Probá de nuevo en un rato.";
}

// ---------- Sesión ----------
let ME = null; // { user, profile }
async function loadMe() {
  const { data: { session } } = await sb.auth.getSession();
  if (!session) { ME = null; return null; }
  const { data: profile } = await sb.from("profiles").select("*").eq("id", session.user.id).maybeSingle();
  ME = { user: session.user, profile };
  return ME;
}
async function requireLogin() {
  if (!ME) { location.href = "ingresar.html?volver=" + encodeURIComponent(location.pathname.split("/").pop() + location.search); return false; }
  return true;
}

// ---------- Subida de imágenes (se comprimen antes de subir) ----------
async function compressImage(file, maxSide = 1600, quality = 0.82) {
  if (!file.type.startsWith("image/")) throw new Error("El archivo no es una imagen");
  const bmp = await createImageBitmap(file);
  const scale = Math.min(1, maxSide / Math.max(bmp.width, bmp.height));
  const c = document.createElement("canvas");
  c.width = Math.round(bmp.width * scale); c.height = Math.round(bmp.height * scale);
  c.getContext("2d").drawImage(bmp, 0, 0, c.width, c.height);
  return await new Promise((res) => c.toBlob(res, "image/jpeg", quality));
}
async function uploadImage(bucket, file, name, opts = {}) {
  const blob = await compressImage(file, opts.maxSide, opts.quality);
  const path = `${ME.user.id}/${name}-${Date.now()}.jpg`;
  const { error } = await sb.storage.from(bucket).upload(path, blob, { contentType: "image/jpeg", upsert: false });
  if (error) throw error;
  return bucket === "media" ? sb.storage.from(bucket).getPublicUrl(path).data.publicUrl : path;
}

// ---------- Barra superior con chat y menú de perfil ----------
function renderTopbar() {
  const bar = document.createElement("header");
  bar.className = "topbar";
  const p = ME && ME.profile;
  const isWorker = p && p.role === "worker";
  const verBadge = !isWorker ? "" :
    p.verification_status === "approved" ? '<em class="badge ver">Verificado</em>' :
    p.verification_status === "pending" ? '<em class="badge pend">En revisión</em>' :
    '<em class="badge brand">Pendiente</em>';
  bar.innerHTML = `
    <div class="topbar-inner">
      <a class="logo" href="index.html" aria-label="Solución Ya, inicio"><img class="logo-img" src="brand/solucion-ya-isologo-horizontal-color.svg" alt="solución YA" width="121" height="40" /></a>
      ${ME ? `
        <a class="icon-btn" href="mensajes.html" id="msgBtn" aria-label="Mensajes" title="Mensajes"><i data-ic=message-circle></i></a>
        <button class="icon-btn avatar-btn" id="meBtn" aria-haspopup="menu" aria-expanded="false" aria-label="Mi cuenta">${avatarHtml(p || {}, 38)}</button>
      ` : `
        <a class="btn ghost sm" href="ingresar.html">Ingresar</a>
        <a class="btn sm" href="registro.html">Crear cuenta</a>
      `}
    </div>
    ${ME ? `
    <nav class="menu" id="meMenu" role="menu" hidden>
      <a class="menu-head" href="perfil.html?id=${esc(ME.user.id)}">${avatarHtml(p || {}, 56)}<div><b>${esc((p && p.full_name) || "Mi cuenta")}</b><small>Ver mi perfil ›</small></div></a>
      ${p && !p.onboarding_done ? '<a class="item" role="menuitem" href="registro.html"><span><i data-ic=square-pen></i></span><span>Completar mi perfil</span><em class="badge brand">Falta</em></a>' : ""}
      ${isWorker ? `
        <a class="item" role="menuitem" href="perfil.html?id=${esc(ME.user.id)}#publicaciones"><span><i data-ic=images></i></span><span>Mis publicaciones</span></a>
        <a class="item" role="menuitem" href="index.html?tab=trabajos"><span><i data-ic=briefcase></i></span><span>Buscar trabajos</span></a>
        <a class="item" role="menuitem" href="billetera.html"><span><i data-ic=wallet></i></span><span>Mi billetera</span></a>
        <a class="item" role="menuitem" href="registro.html?paso=verificacion"><span><i data-ic=id-card></i></span><span>Verificación de identidad</span>${verBadge}</a>
      ` : `
        <a class="item" role="menuitem" href="index.html?tab=trabajos&nuevo=1"><span><i data-ic=plus></i></span><span>Publicar un pedido</span></a>
        <a class="item" role="menuitem" href="index.html?tab=publicaciones"><span><i data-ic=sparkles></i></span><span>Ver trabajos de profesionales</span></a>
      `}
      <a class="item" role="menuitem" href="mensajes.html"><span><i data-ic=message-circle></i></span><span>Mensajes y avisos</span></a>
      ${p && p.role === "admin" ? '<a class="item" role="menuitem" href="admin.html"><span><i data-ic=shield-check></i></span><span>Panel de admin</span></a>' : ""}
      ${Install.canOffer() ? '<button class="item" role="menuitem" id="installBtn"><span><i data-ic=smartphone></i></span><span>Instalar la app</span></button>' : ""}
      <hr>
      <button class="item" role="menuitem" id="logoutBtn"><span><i data-ic=log-out></i></span><span>Cerrar sesión</span></button>
    </nav>` : ""}`;
  document.body.prepend(bar);

  if (ME) {
    const btn = $("#meBtn"), menu = $("#meMenu");
    const close = () => { menu.hidden = true; btn.setAttribute("aria-expanded", "false"); };
    btn.addEventListener("click", (e) => { e.stopPropagation(); menu.hidden = !menu.hidden; btn.setAttribute("aria-expanded", String(!menu.hidden)); });
    document.addEventListener("click", (e) => { if (!menu.contains(e.target)) close(); });
    document.addEventListener("keydown", (e) => { if (e.key === "Escape") close(); });
    refreshUnread();
    const ib = $("#installBtn"); if (ib) ib.addEventListener("click", () => { close(); Install.prompt(); });
    $("#logoutBtn").addEventListener("click", async () => { await sb.auth.signOut(); location.href = "index.html"; });
  }
}

// ---------- Política de cancelación ----------
function cancelPolicyLink(text = "Cómo funciona la reserva") {
  return `<button type="button" class="linkish" data-cancel-policy>${esc(text)}</button>`;
}
function cancelPolicyModal() {
  openModal("Reserva y cancelación", `
    <div class="policy">
      <section><h3>Cómo se paga</h3>
        <dl>
          <dt>Reserva por la app: 15 % del trabajo</dt><dd>7 % es la comisión de Solución Ya y 8 % es un adelanto para el profesional, que se libera cuando el trabajo está hecho.</dd>
          <dt>El resto (85 %), en mano</dt><dd>Se lo pagás al profesional el día del trabajo.</dd>
          <dt>Visitas de diagnóstico</dt><dd>Se pagan completas por la app.</dd>
        </dl></section>
      <section><h3>Si cancela el cliente</h3>
        <dl>
          <dt>Con 24 h o más de anticipación</dt><dd>Se le devuelve la reserva, menos la comisión.</dd>
          <dt>Con menos de 24 h</dt><dd>La reserva queda para el profesional.</dd>
          <dt>Si contrató para el mismo día</dt><dd>Tiene 30 minutos después de pagar para cancelar y que se le devuelva la reserva (menos la comisión). Después, la reserva queda para el profesional.</dd>
        </dl></section>
      <section><h3>Si cancela el profesional</h3>
        <dl>
          <dt>Con 24 h o más de anticipación</dt><dd>Se le devuelve toda la reserva al cliente.</dd>
          <dt>Con menos de 24 h</dt><dd>Se le devuelve toda la reserva al cliente y el profesional recibe una penalización.</dd>
        </dl></section>
      <section><h3>Si el profesional no aparece</h3>
        <dl>
          <dt>Pasada 1 hora del horario acordado</dt><dd>El cliente lo avisa desde la reserva. Se le devuelve toda la reserva y el profesional recibe una penalización. El profesional tiene 24 h para rechazar el aviso; en ese caso lo revisa el equipo de Solución Ya.</dd>
        </dl></section>
      <p class="small muted"><b>Penalizaciones:</b> con 3 en 90 días, el profesional no puede postularse a nuevos trabajos hasta que venzan.</p>
    </div>`);
}
document.addEventListener("click", (e) => {
  if (e.target.closest("[data-cancel-policy]")) { e.preventDefault(); cancelPolicyModal(); }
});

// ---------- App instalable (PWA) ----------
const Install = (() => {
  let deferred = null;
  const standalone = () => matchMedia("(display-mode: standalone)").matches || navigator.standalone === true;
  const ua = navigator.userAgent;
  const isIOS = /iphone|ipad|ipod/i.test(ua) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
  const isMobile = isIOS || /android/i.test(ua);
  const KEY = "sy_install_dismissed";
  const dismissedRecently = () => Date.now() - Number(localStorage.getItem(KEY) || 0) < 7 * 864e5;

  if ("serviceWorker" in navigator && (location.protocol === "https:" || location.hostname === "localhost")) {
    addEventListener("load", () => navigator.serviceWorker.register("sw.js").catch(() => {}));
  }
  addEventListener("beforeinstallprompt", (e) => { e.preventDefault(); deferred = e; maybeCard(); });
  addEventListener("appinstalled", () => { deferred = null; hideCard(); toast("¡Listo! Ya tenés Solución Ya en tu celular."); });

  function canOffer() { return !standalone() && (!!deferred || isIOS); }

  async function prompt() {
    hideCard();
    if (deferred) {
      deferred.prompt();
      const { outcome } = await deferred.userChoice;
      deferred = null;
      if (outcome !== "accepted") localStorage.setItem(KEY, Date.now());
      return;
    }
    openModal("Instalá Solución Ya", `
      <p class="muted">Tenela en la pantalla de inicio, como cualquier app. Son 3 pasos:</p>
      <ol class="steps">
        <li>Tocá <b>Compartir</b> <span class="kbd"><i data-ic=share></i></span> abajo en Safari.</li>
        <li>Elegí <b>Agregar a inicio</b> <span class="kbd"><i data-ic=plus></i></span>.</li>
        <li>Tocá <b>Agregar</b>. ¡Listo!</li>
      </ol>
      <p class="small muted">Si estás en Chrome o en otra app (Instagram, WhatsApp), primero abrí este link en <b>Safari</b>.</p>`);
  }

  function hideCard() { const c = document.getElementById("installCard"); if (c) c.remove(); }
  function maybeCard() {
    if (!isMobile || !canOffer() || dismissedRecently() || document.getElementById("installCard")) return;
    if (!document.body) return addEventListener("DOMContentLoaded", maybeCard);
    const c = document.createElement("div");
    c.id = "installCard"; c.className = "install-card"; c.setAttribute("role", "region"); c.setAttribute("aria-label", "Instalar la app");
    c.innerHTML = `<img src="icons/icon-192.png" alt="" width="44" height="44">
      <div><b>Instalá Solución Ya</b><small>Abrila desde tu pantalla de inicio, como una app.</small></div>
      <button class="btn sm" id="icGo">Instalar</button><button class="x" id="icX" aria-label="Ahora no"><i data-ic=x></i></button>`;
    document.body.appendChild(c);
    c.querySelector("#icGo").addEventListener("click", prompt);
    c.querySelector("#icX").addEventListener("click", () => { localStorage.setItem(KEY, Date.now()); hideCard(); });
  }
  // En iPhone no hay aviso automático: mostramos la tarjeta a los pocos segundos.
  if (isIOS) setTimeout(maybeCard, 4000);
  return { canOffer, prompt };
})();

// ---------- Avisos no leídos (punto en el ícono de mensajes) ----------
async function refreshUnread() {
  if (!ME) return;
  const [n, c] = await Promise.all([
    sb.from("notifications").select("id", { count: "exact", head: true }).eq("user_id", ME.user.id).is("read_at", null),
    sb.rpc("unread_messages")
  ]);
  const count = (n.count || 0) + (Number(c.data) || 0);
  const btn = document.getElementById("msgBtn");
  if (!btn) return;
  const dot = btn.querySelector(".dot");
  if (count && !dot) btn.insertAdjacentHTML("beforeend", '<span class="dot" aria-hidden="true"></span>');
  if (!count && dot) dot.remove();
  btn.setAttribute("aria-label", count ? `Mensajes (${count} sin leer)` : "Mensajes");
}

// ---------- Reseñas: "Trabajo hecho para" ----------
const REVIEW_SELECT = "id,punctuality,cleanliness,price,quality,comment,reply,created_at,reviewer:profiles!reviews_reviewer_id_fkey(full_name,avatar_url)";
function reviewAvg(r) { return (Number(r.punctuality) + Number(r.cleanliness) + Number(r.price) + Number(r.quality)) / 4; }
function starRow(n) { const k = Math.round(n); return `<span class="stars" aria-label="${String(n).replace(".", ",")} de 5">${"★".repeat(k)}${"☆".repeat(5 - k)}</span>`; }
function doneForHtml(p) {
  if (!p || !p.done_for) return "";
  const r = p.review, avg = r ? reviewAvg(r) : null;
  return `<button type="button" class="donefor-line" ${r ? `data-review='${esc(JSON.stringify(r))}'` : "disabled"}>
    <i data-ic=circle-check></i> Trabajo hecho para: <b>${esc(p.done_for)}</b>
    ${r ? `${starRow(avg)} <span class="num">${avg.toFixed(1).replace(".", ",")}</span>` : '<span class="muted small">· esperando reseña</span>'}</button>`;
}
function reviewDetailModal(r) {
  const avg = reviewAvg(r), rows = [["Puntualidad", r.punctuality], ["Prolijidad y limpieza", r.cleanliness], ["Precio justo", r.price], ["Calidad del trabajo", r.quality]];
  openModal("Reseña", `
    <div style="display:flex;gap:10px;align-items:center">${r.reviewer ? avatarHtml(r.reviewer, 40) : ""}
      <div><b>${esc((r.reviewer && r.reviewer.full_name) || "Cliente")}</b><div class="small muted">${r.created_at ? esc(timeAgo(r.created_at)) : ""}</div></div>
      <div style="margin-left:auto;text-align:right">${starRow(avg)}<div class="num" style="font-weight:700">${avg.toFixed(1).replace(".", ",")}</div></div></div>
    <div style="margin-top:12px">${rows.map(([l, v]) => `<div style="display:flex;justify-content:space-between;padding:6px 0;border-bottom:1px solid var(--line)"><span>${l}</span>${starRow(Number(v))}</div>`).join("")}</div>
    ${r.comment ? `<p style="margin-top:12px">“${esc(r.comment)}”</p>` : ""}
    ${r.reply ? `<p class="small" style="margin-top:8px;background:var(--field);padding:10px;border-radius:12px"><b>Respuesta del profesional:</b> ${esc(r.reply)}</p>` : ""}`);
}
document.addEventListener("click", (e) => {
  const b = e.target.closest && e.target.closest("[data-review]");
  if (b) { try { reviewDetailModal(JSON.parse(b.dataset.review)); } catch (_) {} }
});

// ---------- Dirección del trabajo (privada hasta la reserva) ----------
function addressFieldsHtml(a, opts = {}) {
  a = a || {};
  return `<fieldset class="addr" style="border:0;padding:0;margin:0;display:grid;gap:12px">
    <div class="f-label" style="margin:0">Dirección del trabajo ${opts.optional ? '<span class="hint">(opcional por ahora)</span>' : ""}
      <span class="alert info small" style="display:block;margin-top:6px;font-weight:500"><i data-ic=lock></i> <b>Por seguridad, tus datos no se comparten con nadie hasta el momento de la reserva.</b> Solo los ve el profesional que reserves, cuando la reserva esté paga.</span></div>
    <label class="f">Calle y número<input data-addr="street" maxlength="120" autocomplete="street-address" placeholder="Ej: Av. Cabildo 2450" value="${esc(a.street || "")}"></label>
    <div class="row2"><label class="f">Piso / depto <span class="hint">(opcional)</span><input data-addr="unit" maxlength="40" placeholder="Ej: 3° B" value="${esc(a.unit || "")}"></label>
      <label class="f">Entre calles <span class="hint">(opcional)</span><input data-addr="between_streets" maxlength="120" placeholder="Ej: Mendoza y Olazábal" value="${esc(a.between_streets || "")}"></label></div>
    <label class="f">Indicaciones <span class="hint">(opcional)</span><input data-addr="notes" maxlength="300" placeholder="Ej: timbre B, hay perro, estacionar en la esquina" value="${esc(a.notes || "")}"></label>
  </fieldset>`;
}
function readAddress(root) {
  const v = (k) => { const el = root.querySelector(`[data-addr="${k}"]`); return el ? el.value.trim() : ""; };
  return { street: v("street"), unit: v("unit") || null, between_streets: v("between_streets") || null, notes: v("notes") || null };
}
async function saveAddress(jobId, addr) {
  const { error } = await sb.from("job_addresses").upsert({ job_id: jobId, ...addr, updated_at: new Date().toISOString() });
  if (error) throw error;
}
function mapsUrl(a) { return "https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent(`${a.street}, Buenos Aires, Argentina`); }

// ---------- Modal simple ----------
function openModal(title, bodyHtml) {
  const m = document.createElement("div");
  m.className = "modal";
  m.innerHTML = `<div class="modal-box" role="dialog" aria-modal="true" aria-label="${esc(title)}">
    <div class="modal-top"><h2>${esc(title)}</h2><button class="x" aria-label="Cerrar"><i data-ic=x></i></button></div>${bodyHtml}</div>`;
  const close = () => m.remove();
  m.addEventListener("click", (e) => { if (e.target === m) close(); });
  $(".x", m).addEventListener("click", close);
  document.body.appendChild(m);
  return { el: m, close };
}

// ---------- Servicios fijos / planes de mantenimiento ----------
const FREQS = { unica: "Una vez", semanal: "Semanal", quincenal: "Cada 15 días", mensual: "Mensual" };
// Comisión de cada reserva: la calcula la base (prepare_booking), acá solo se muestra
const FEE_REASONS = { fundador: "Fundador", trabajo_gratis: "Trabajo sin comisión", mes_gratis: "Mes sin comisión", repite_pro: "Cliente que repite · Pro", repite: "Cliente que repite", nuevo: "Cliente nuevo" };
function feeLabel(b) {
  if (!b || !b.fee_reason) return "";
  const pct = (Number(b.fee_rate || 0) * 100).toLocaleString("es-AR", { maximumFractionDigits: 1 });
  return `${FEE_REASONS[b.fee_reason] || b.fee_reason} · ${pct} %`;
}
const SERVICE_IDEAS = {
  "piletero": [["Mantenimiento de pileta", "mensual", "Limpieza de fondo y paredes, control de cloro y pH, limpieza de filtro."], ["Puesta en marcha de pileta", "unica", "Tratamiento del agua verde, limpieza completa y arranque del filtro."]],
  "jardinero": [["Corte de pasto y bordes", "quincenal", "Corte, bordeado y retiro de pasto."], ["Mantenimiento de jardín", "mensual", "Corte, poda liviana y limpieza de canteros."]],
  "aire-acondicionado": [["Service de split", "unica", "Limpieza de filtros, unidad interior y exterior, control de gas."], ["Instalación de split hasta 3000 fg", "unica", "Instalación estándar con hasta 3 m de cañería."]],
  "fumigacion": [["Fumigación preventiva", "mensual", "Control de cucarachas, hormigas y arañas en casa o departamento."]],
  "electricista": [["Revisión eléctrica completa", "unica", "Tablero, disyuntor, térmicas y tomas."]],
  "plomero": [["Destapación simple", "unica", "Pileta de cocina, baño o inodoro."]],
  "heladeras": [["Diagnóstico de heladera a domicilio", "unica", "Revisión y presupuesto del arreglo."]]
};
function serviceCardHtml(s, opts) {
  const own = opts && opts.own, canRequest = opts && opts.canRequest;
  const t = tradeById(s.trade_id);
  return `<div class="svc${s.active === false ? " off" : ""}">
    <div class="svc-top"><b>${esc(s.title)}</b><span class="num svc-price">${money(s.price)}</span></div>
    <div class="svc-meta">${s.frequency !== "unica" ? `<span class="badge brand"><i data-ic=repeat></i> ${FREQS[s.frequency]}</span>` : `<span class="badge gray">${FREQS.unica}</span>`}${t ? ` <span class="muted small"><i data-ic=${t.icon}></i> ${esc(t.short)}</span>` : ""}${s.active === false ? ' <span class="badge gray">Pausado</span>' : ""}</div>
    ${s.description ? `<p class="small muted">${esc(s.description)}</p>` : ""}
    ${own ? `<button class="btn ghost sm" data-svc-edit="${s.id}"><i data-ic=pencil></i> Editar</button>` : canRequest ? `<button class="btn sm" data-svc-req="${s.id}">Pedir este servicio</button>` : ""}
  </div>`;
}
// Formulario para crear o editar un servicio. tradeIds: oficios del profesional.
function serviceFormModal(svc, tradeIds, onSaved) {
  const trades = (tradeIds && tradeIds.length ? tradeIds : TRADES.map((t) => t.id)).map(tradeById).filter(Boolean);
  const ideas = trades.flatMap((t) => (SERVICE_IDEAS[t.id] || []).map((i) => ({ trade: t.id, title: i[0], freq: i[1], desc: i[2] })));
  const s = svc || { trade_id: trades[0] && trades[0].id, frequency: "unica" };
  const m = openModal(svc ? "Editar servicio" : "Nuevo servicio fijo", `<form class="form" id="svf" novalidate>
    ${!svc && ideas.length ? `<div><div class="f-label">Ideas para arrancar</div><div class="chips">${ideas.map((i, k) => `<button type="button" class="chip" data-idea="${k}">${esc(i.title)}</button>`).join("")}</div></div>` : ""}
    <label class="f">Oficio <select id="svt">${trades.map((t) => `<option value="${t.id}"${t.id === s.trade_id ? " selected" : ""}>${esc(t.name)}</option>`).join("")}</select></label>
    <label class="f">Nombre del servicio <input id="svn" maxlength="80" value="${esc(s.title || "")}" placeholder="Ej: Mantenimiento de pileta"></label>
    <label class="f">Qué incluye <textarea id="svd" maxlength="600" placeholder="Contá bien qué incluye y qué no, así el cliente sabe qué esperar.">${esc(s.description || "")}</textarea></label>
    <label class="f">Precio <div class="phone"><span>$</span><input id="svp" class="num" inputmode="numeric" value="${s.price ? Math.round(s.price) : ""}" placeholder="45000"></div>
      <span class="hint">Precio fijo por cada visita. Si es un plan, es lo que cobrás cada vez.</span></label>
    <div><div class="f-label">Cada cuánto</div><div class="chips" id="svfq">${Object.entries(FREQS).map(([k, v]) => `<button type="button" class="chip" data-f="${k}" aria-pressed="${k === s.frequency}">${v}</button>`).join("")}</div></div>
    ${svc ? `<label class="check"><input type="checkbox" id="sva" ${svc.active === false ? "" : "checked"}> <span>Visible en mi perfil</span></label>` : ""}
    <p class="alert err" id="sverr" hidden></p>
    <button class="btn block" id="svgo">${svc ? "Guardar" : "Crear servicio"}</button>
    ${svc ? '<button type="button" class="btn ghost block" id="svdel">Borrar servicio</button>' : ""}
  </form>`);
  let freq = s.frequency || "unica";
  const setFreq = (f) => { freq = f; $$("#svfq .chip", m.el).forEach((c) => c.setAttribute("aria-pressed", String(c.dataset.f === f))); };
  $$("#svfq .chip", m.el).forEach((c) => c.addEventListener("click", () => setFreq(c.dataset.f)));
  $$("[data-idea]", m.el).forEach((c) => c.addEventListener("click", () => {
    const i = ideas[c.dataset.idea];
    $("#svt", m.el).value = i.trade; $("#svn", m.el).value = i.title; $("#svd", m.el).value = i.desc; setFreq(i.freq); $("#svp", m.el).focus();
  }));
  const err = $("#sverr", m.el);
  $("#svf", m.el).addEventListener("submit", async (e) => {
    e.preventDefault();
    const row = { trade_id: $("#svt", m.el).value || null, title: $("#svn", m.el).value.trim(), description: $("#svd", m.el).value.trim() || null,
      price: Number($("#svp", m.el).value.replace(/\D/g, "")), frequency: freq };
    if (svc) row.active = $("#sva", m.el).checked;
    if (row.title.length < 4) { err.textContent = "Poné un nombre para el servicio."; err.hidden = false; return; }
    if (!row.price || row.price < 1000) { err.textContent = "Poné el precio (mínimo $1.000)."; err.hidden = false; return; }
    const go = $("#svgo", m.el); go.disabled = true;
    const q = svc ? sb.from("worker_services").update(row).eq("id", svc.id) : sb.from("worker_services").insert({ ...row, worker_id: ME.user.id });
    const { error } = await q;
    go.disabled = false;
    if (error) { err.textContent = friendlyError(error); err.hidden = false; return; }
    m.close(); toast(svc ? "Servicio guardado" : "¡Servicio creado! Ya aparece en tu perfil."); if (onSaved) onSaved();
  });
  const del = $("#svdel", m.el);
  if (del) del.addEventListener("click", async () => {
    if (!confirm("¿Borrar este servicio?")) return;
    const { error } = await sb.from("worker_services").delete().eq("id", svc.id);
    if (error) return toast(friendlyError(error));
    m.close(); toast("Servicio borrado"); if (onSaved) onSaved();
  });
}
// El cliente pide un servicio fijo: se abre el chat con el precio ya puesto.
function requestServiceModal(s, workerName) {
  if (!ME) return (location.href = "registro.html");
  if (!ME.profile || !ME.profile.onboarding_done) return (location.href = "registro.html");
  const m = openModal(`Pedir: ${s.title}`, `<form class="form" id="rsf" novalidate>
    <div class="card" style="padding:12px;background:var(--field);box-shadow:none"><div class="svc-top"><b>${esc(s.title)}</b><span class="num svc-price">${money(s.price)}</span></div>
      <div class="small muted">${FREQS[s.frequency]}${s.description ? " · " + esc(s.description) : ""}</div></div>
    <label class="f">Zona <select id="rsz">${zoneOptions(ME.profile.zone)}</select></label>
    <label class="f">Contale lo que necesite saber <span class="hint">(opcional)</span><textarea id="rsd" maxlength="800" placeholder="Ej: pileta de 8 x 4, el agua está un poco verde, hay que entrar por el costado de la casa."></textarea></label>
    <p class="small muted"><i data-ic=lock></i> Se abre un chat con ${esc(workerName)} con este precio. Coordinan el día y reservás por la app.</p>
    <p class="alert err" id="rserr" hidden></p>
    <button class="btn block" id="rsgo">Pedir servicio</button></form>`);
  $("#rsf", m.el).addEventListener("submit", async (e) => {
    e.preventDefault();
    const err = $("#rserr", m.el), zone = $("#rsz", m.el).value;
    if (!zone) { err.textContent = "Elegí tu zona."; err.hidden = false; return; }
    const go = $("#rsgo", m.el); go.disabled = true; go.textContent = "Abriendo el chat…";
    const { data, error } = await sb.rpc("request_service", { p_service: s.id, p_zone: zone, p_details: $("#rsd", m.el).value.trim() || null });
    if (error) { err.textContent = friendlyError(error); err.hidden = false; go.disabled = false; go.textContent = "Pedir servicio"; return; }
    location.href = "chat.html?a=" + data;
  });
}
