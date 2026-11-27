==============================================================================
                    PREP404 LAB AI FLEET - DEPLOYMENT PACK
==============================================================================

This folder contains everything needed to deploy Ollama + Cloudflare Tunnel
across the 34 lab machines (labpc2 to labpc35) WITHOUT Administrator rights.

FOLDER CONTENTS:
- OllamaSetup.exe       : Offline installer for Ollama.
- cloudflared.exe       : Standalone Cloudflare tunnel binary.
- deploy_this_pc.bat    : Interactive 1-click deployer script.
- pull_models.bat       : Interactive model download script (Qwen 2.5 Coder, VL, etc.).
- tokens.txt            : Master list of all 34 URLs and Cloudflare tokens.
- startup_scripts/      : Pre-generated VBS startup scripts for labpc2 through labpc35.

------------------------------------------------------------------------------
HOW TO SET UP A LAB PC IN 2 MINUTES:
------------------------------------------------------------------------------
1. Copy this "remote_ai_service" folder onto a USB drive or shared network drive.
2. Plug it into the target PC (e.g. Lab PC 12).
3. If Ollama is not installed yet:
   - Double-click "OllamaSetup.exe" and let it finish.
4. Double-click "deploy_this_pc.bat":
   - When asked for the PC number, enter: 12
   - It will automatically:
     a) Copy cloudflared.exe to the user profile
     b) Install the labpc12 startup VBS to the user Startup folder
     c) Set CORS (OLLAMA_ORIGINS=*) and keep-alive (OLLAMA_KEEP_ALIVE=-1)
     d) Immediately start Ollama and the tunnel silently in the background
5. Double-click "pull_models.bat" and press 1 to pull the 3 models (7b + 14b + 2.5-vl:7b).
6. Done! The PC will now be live at: https://labpc12.benchly.live
   Every time the user logs in, the services automatically launch in the background.

------------------------------------------------------------------------------
POWER / SLEEP SETTING (IMPORTANT):
------------------------------------------------------------------------------
Make sure the PC does not go to sleep:
Press Win + I -> System -> Power & sleep -> Set Sleep to "Never".
==============================================================================