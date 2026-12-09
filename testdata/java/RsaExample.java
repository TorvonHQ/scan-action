import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.NoSuchAlgorithmException;

// Test input for the Action: the scan must report at least this RSA use.
class RsaExample {
    KeyPair generate() throws NoSuchAlgorithmException {
        KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
        return generator.generateKeyPair();
    }
}
