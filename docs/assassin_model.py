"""Shared right-facing assassin head, hood seams, and coat construction."""
def head(open_eye=True):
    eye = '<path d="M 10 -74 q 2 -1 3 .2 l -1 2 -2 .3 z" fill="#dfd4b4"/><path d="M 11.7 -73.7h1" stroke="#383833" stroke-width="1.1"/>' if open_eye else '<path d="M 9 -73 q 2 1 4 .2" fill="none" stroke="#5a4c43" stroke-width="1"/>'
    return """<path d="M -5 -77 Q 5 -80 11 -76 L 13 -73 18 -71 16 -69 Q 16 -65 12 -64 L 5 -61 -4 -67 Z" fill="#bba181"/>
<path d="M 4 -67 Q 10 -63 15 -66 L 11 -63 5 -62 -1 -65 Z" fill="#937d68"/>
<path d="M -18 -66 Q -22 -76 -13 -85 L -7 -91 Q -3 -92 4 -88 L 13 -83 16 -78 Q 10 -79 5 -74 L 1 -64 Q -4 -61 -7 -56 L -17 -60 Z" fill="#3a4b43" stroke="#303a37" stroke-width=".85" stroke-linejoin="round"/>
<path d="M -17 -70 Q -18 -77 -11 -83 L -6 -88 Q -.5 -88 6 -83 L 1 -82 Q -7 -79 -10 -71 L -12 -63 Z" fill="#647158"/>
<path d="M -13 -76 Q -9 -83 -5 -84 L 2 -83 -4 -81 -10 -75 Z" fill="#75806a" opacity=".58"/>
<path d="M 5 -75 Q 9 -79 14 -77 L 13 -76 8 -75 Z" fill="#8f8869"/>
<path d="M -12 -65 Q -8 -66 -6 -61 L -8 -59 -13 -60 Z" fill="#776447"/>
<path d="M -10 -64 l 2 1 -1 2 -2 -1 z" fill="#baa171"/>
""" + eye

def coat_trim(hem_lift=0):
    return f"""<path d="M -12 -45 Q -7 -50 -4 -49 L -6 -40 -11 -36 Z" fill="#879078" opacity=".49"/>
<path d="M 7 -39 Q 10 -41 11 -39 L 11 -36 7 -35 Z" fill="#a3916d"/>
<path d="M 8 -39 l 1 .1 -1 2 -1 .2 Z" fill="#625746"/>
<path d="M -12 {-25-hem_lift} Q -8 {-30-hem_lift} -2 {-29-hem_lift} L -4 {-24-hem_lift} -12 {-23-hem_lift} Z" fill="#687360"/>
<path d="M -11 {-25-hem_lift} l 2 -2 m 1 1 l 2 -2 m 1 1 l 1 -1" fill="none" stroke="#b1a17e" stroke-width=".7" opacity=".75"/>
"""
