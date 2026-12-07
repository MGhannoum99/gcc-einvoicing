# Spike helper: makes a local secp256k1 key and a ZATCA developer-portal CSR (Base64 of PEM) in csr.b64.
# Usage: python3 tools/spike/make_csr.py /tmp/key.pem   (never commit the key)
import sys, base64, hashlib
sys.path.insert(0, "/home/user/gcc-einvoicing/tools/reference")
import zatca_reference as z
from cryptography.hazmat.primitives.asymmetric import ec, utils
from cryptography.hazmat.primitives import hashes, serialization
key = ec.generate_private_key(ec.SECP256K1())
open(sys.argv[1] if len(sys.argv)>1 else "key.pem","wb").write(key.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()))
nums = key.public_key().public_numbers()
pub = z.spki(nums.x.to_bytes(32,"big"), nums.y.to_bytes(32,"big"))
subject = z.seq(z.rdn("2.5.4.6","SA",True)+z.rdn("2.5.4.11","Riyadh Branch")+z.rdn("2.5.4.10","Cloud IT Service Test")+z.rdn("2.5.4.3","EGS1"))
template = z.seq(z.oid("1.3.6.1.4.1.311.20.2")+z.octets(z.printable("TSTZATCA-Code-Signing")))
dirname = z.seq(z.rdn("2.5.4.4","1-CIT|2-BC|3-ed22f1d8-e6a2-1118-9b58-d9a8f11e445f")+z.rdn("0.9.2342.19200300.100.1.1","399999999900003")+z.rdn("2.5.4.12","1100")+z.rdn("2.5.4.26","Riyadh")+z.rdn("2.5.4.15","Technology"))
san = z.seq(z.oid("2.5.29.17")+z.octets(z.seq(z.ctx(4,dirname))))
attrs = z.ctx(0, z.seq(z.oid("1.2.840.113549.1.9.14")+z.set_of(z.seq(template+san))))
info = z.seq(z.tlv(0x02,b"\x00")+subject+pub+attrs)
sig = key.sign(hashlib.sha256(info).digest(), ec.ECDSA(utils.Prehashed(hashes.SHA256())))
der = z.seq(info+z.seq(z.oid("1.2.840.10045.4.3.2"))+z.bitstring(sig))
b64 = base64.b64encode(der).decode()
pem = "-----BEGIN CERTIFICATE REQUEST-----\n"+"\n".join(b64[i:i+64] for i in range(0,len(b64),64))+"\n-----END CERTIFICATE REQUEST-----"
open("csr.b64","w").write(base64.b64encode(pem.encode()).decode())
print(len(open("csr.b64").read()))
