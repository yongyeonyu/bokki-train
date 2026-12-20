// Run only for the owner's paired iPad after approval. No credential in arguments,
// stdout, source, app bundle or plaintext transfer files.
import fs from 'node:fs'
import {createECDH,createCipheriv,randomBytes,hkdfSync} from 'node:crypto'
const [publicFile,providerFile,destination]=process.argv.slice(2)
const {model,resource}=JSON.parse(fs.readFileSync(providerFile))
const token=process.env.AZURE_OPENAI_API_KEY
if(!token || !model || !resource)throw Error("Missing configuration")
const peer=fs.readFileSync(publicFile)
if(peer.length!==65 || peer[0]!==4)throw Error("Invalid public key")
const ecdh=createECDH('prime256v1')
const pub=ecdh.generateKeys()
const secret=ecdh.computeSecret(peer)
const key=hkdfSync("sha256",secret,peer,"dispatch-q",32)
const iv=randomBytes(12)
const cipher=createCipheriv("aes-256-gcm",key,iv)
const bytes=cipher.update(JSON.stringify({resource,model,token}),"utf8")
fs.writeFileSync(destination,Buffer.concat([pub,iv,bytes,cipher.final(),cipher.getAuthTag()]),{mode:0o600,flag:"wx"})
