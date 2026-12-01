"""Validate an ignored release configuration and print commands, never build/deploy.
Usage: python3 tool/release/prepare.py config/production.local.json
Does not echo configuration values. Signing files remain outside source control.
"""
import json, re, sys
from pathlib import Path
from urllib.parse import urlparse

def validate(c):
    if c.get('APP_ENV') != 'production': raise ValueError('APP_ENV must be production')
    required = ['SUPABASE_URL','SUPABASE_ANON_KEY','GOOGLE_WEB_CLIENT_ID','GOOGLE_IOS_CLIENT_ID','GOOGLE_IOS_REVERSED_CLIENT_ID',
                'ADMOB_ANDROID_APP_ID','ADMOB_IOS_APP_ID','ADMOB_ANDROID_INTERSTITIAL_ID','ADMOB_IOS_INTERSTITIAL_ID',
                'ADMOB_ANDROID_REWARDED_ID','ADMOB_IOS_REWARDED_ID','REVENUECAT_PUBLIC_SDK_KEY',
                'SUPPORT_CONTACT','PRIVACY_URL','TERMS_URL','DELETION_URL','ANDROID_STORE_URL','IOS_STORE_URL']
    for key in required:
        value = c.get(key,'')
        if not isinstance(value,str) or not value.strip() or any(x in value.upper() for x in ['YOUR_', 'PLACEHOLDER', 'TODO', 'EXAMPLE.COM']): raise ValueError('missing/unapproved field: '+key)
        if key.startswith('ADMOB_') and ('3940256099942544' in value or not re.fullmatch(r'ca-app-pub-\d+[~/]\d+',value)): raise ValueError('invalid production advertising configuration')
        if key.endswith('_URL') and (urlparse(value).scheme != 'https' or urlparse(value).hostname in ['localhost','127.0.0.1']): raise ValueError('HTTPS public URL required: '+key)
    key=c['SUPABASE_ANON_KEY']
    if key.startswith('sb_secret_'): raise ValueError('server-only key forbidden')
    if key.count('.') == 2:
        import base64
        payload=json.loads(base64.urlsafe_b64decode(key.split('.')[1]+'==='))
        if payload.get('role') != 'anon': raise ValueError('only public anon key permitted')
    elif not key.startswith('sb_publishable_'): raise ValueError('publishable key required')
    if c['REVENUECAT_PUBLIC_SDK_KEY'].startswith('sk_'): raise ValueError('RevenueCat server key forbidden')

if __name__=='__main__':
    try:
        path=Path(sys.argv[1])
        if path.name != 'production.local.json': raise ValueError('use ignored production.local.json')
        validate(json.loads(path.read_text()))
        print('Configuration shape accepted; provider ownership and public URLs still require M20 evidence.')
        print('No build or deployment executed. Follow docs/release-runbook.md.')
    except Exception as error:
        print(str(error) if isinstance(error,ValueError) else 'Configuration unavailable',file=sys.stderr)
        sys.exit(1)
