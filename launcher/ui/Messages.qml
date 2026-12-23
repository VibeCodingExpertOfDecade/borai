import QtQuick

// Translate messages at the bridge boundary. Keep account, profile and file names intact.
QtObject {
    readonly property var translations:({
        "Sprawdź katalog modów borai.":"Check the borai mods folder.",
        "Wybierz tryb wydajności.":"Choose a performance preset.",
        "Nieprawidłowa ścieżka moda borai.":"Invalid borai mod path.",
        "Nieznany adres moda borai.":"Unknown borai mod address.",
        "Nieobsługiwany profil.":"Unsupported profile.",
        "Brak wydania borai dla tej wersji.":"No borai release for this version.",
        "Sprawdź pliki moda borai.":"Check the borai mod files.",
        "Niezgodne wersje gry i Javy.":"The Java and game versions are incompatible.",
        "Wybierz dostępny limit pamięci.":"Choose an available RAM limit.",
        "Nierozpoznany serwer plików gry.":"Unknown game file server.",
        "Nie udało się odnowić sesji. Spróbuj ponownie.":"Could not refresh the session. Try again.",
        "Wybierz bieżący profil borai.":"Select the current borai profile.",
        "Wybierz profil z Fabric, aby zobaczyć mody.":"Choose a Fabric profile to view mods.",
        "Zmiana modów jest dostępna w profilach borai.":"Choose a borai profile to manage mods.",
        "Wybierz profil borai i tryb grafiki.":"Choose a borai profile and a graphics preset.",
        "Nieprawidłowe ustawienia gry.":"Invalid game settings.",
        "Najpierw wyloguj zapamiętane konto.":"Sign out of the saved account first.",
        "Microsoft zwrócił nieprawidłowy kod.":"Microsoft returned an invalid code.",
        "Nie rozpoznano adresu logowania Microsoft. Spróbuj ponownie.":"Unrecognized Microsoft sign-in URL. Try again.",
        "Minecraft zwrócił zbyt krótki czas sesji. Spróbuj ponownie później.":"Minecraft returned too short a session. Try again later.",
        "Minecraft odrzucił aplikację (403). Sprawdź dostęp do Java Edition lub użyj własnego zatwierdzonego ID.":"Minecraft rejected the app (403). Check Java Edition access or use your own approved app ID.",
        "Microsoft odrzucił aplikację. Sprawdź jej ID i ustawienia logowania kodem.":"Microsoft rejected the app. Check its ID and device code settings.",
        "Niepoprawny opis zależności moda.":"Invalid mod dependency information.",
        "Tego pliku nie można przełączyć.":"This file cannot be toggled.",
        "W folderze są dwie kopie moda.":"There are two copies of the mod in this folder.",
        "Wybierz unikalną nazwę profilu (1–32 znaki).":"Use a unique name of 1–32 letters, numbers, spaces or . + ( ) _ -",
        "Nieprawidłowe ustawienia profilu.":"Invalid profile settings.",
        "Nieznany profil gry.":"Unknown game profile.",
        "Zapisano nazwę profilu.":"Profile name saved.",
        "Usunięto profil z listy.":"Profile removed from the list.",
        "Ten profil jest już uruchomiony.":"This profile is running. Close Minecraft before saving changes.",
        "Sprawdź plik options.txt.":"Check the options.txt file.",
        "Nieprawidłowa opcja grafiki.":"Invalid graphics option.",
        "Zapisano ustawienia grafiki • Maks. FPS":"Graphics saved • Max FPS",
        "Zapisano ustawienia grafiki • Balans":"Graphics saved • Balanced",
        "Sprawdzam mody borai…":"Checking borai mods…",
        "Sprawdzam Fabric Loader 0.20.1…":"Checking Fabric Loader 0.20.1…",
        "Odnawiam sesję Microsoft…":"Refreshing Microsoft session…",
        "Pobieram jednorazowy kod od Microsoft…":"Requesting a code from Microsoft…",
        "Wpisz kod tylko na stronie Microsoft. Nie udostępniaj go innym.":"Only enter this code on the Microsoft website. Keep it private.",
        "Sprawdzam konto Xbox i dostęp do Minecraft Java…":"Checking your Xbox account and Minecraft Java access…",
        "Wylogowano z borai.":"Signed out of borai.",
        "Nie usunięto konta. Odblokuj magazyn kluczy i ponownie kliknij Wyloguj.":"Unlock the keyring and try signing out again.",
        "Nie udało się odnowić sesji. Zaloguj się ponownie kodem Microsoft.":"Could not refresh the session. Sign in again with a Microsoft code.",
        "Nie udało się odnowić sesji Microsoft. Spróbuj ponownie.":"Could not refresh the Microsoft session. Try again.",
        "Sesja wygasła. Zaloguj się ponownie kodem Microsoft.":"Session expired. Sign in again with a Microsoft code.",
        "Nieprawidłowy identyfikator aplikacji. Wybierz mcauth3 lub podaj własny UUID.":"Invalid app ID. Use mcauth3 or enter your own UUID.",
        "Microsoft nie odnowił sesji. Spróbuj ponownie później.":"Microsoft did not refresh the session. Try again later.",
        "Kod wygasł lub logowanie zostało odrzucone. Pobierz nowy kod.":"Code expired or sign-in was declined. Request another code.",
        "Na tym koncie nie znaleziono profilu Minecraft Java.":"No Minecraft Java profile found on this account.",
        "Kod wygasł. Pobierz nowy kod.":"Code expired. Request a new one.",
        "Logowanie Microsoft nie powiodło się.":"Microsoft sign-in failed.",
        "To konto nie ma aktywnego dostępu do Minecraft Java.":"This account does not have access to Minecraft Java.",
        "Włączono mod.":"Mod enabled.",
        "Wyłączono mod.":"Mod disabled.",
        "Wybierz lokalny plik JAR do 256 MB.":"Choose a local JAR file up to 256 MB.",
        "Wybierz kliencki mod Fabric z plikiem fabric.mod.json.":"Choose a client-side Fabric mod containing fabric.mod.json.",
        "Plik już istnieje w profilu.":"File already exists in this profile.",
        "Ten plik należy do paczki borai.":"This file is part of borai.",
        "Włącz Cloth Config przed AppleSkin.":"Enable Cloth Config before AppleSkin.",
        "Włącz Cloth Config przed Mod Menu.":"Enable Cloth Config before Mod Menu.",
        "Najpierw wyłącz AppleSkin lub Mod Menu.":"Disable AppleSkin or Mod Menu first.",
        "Nie znaleziono moda. Odśwież listę.":"Mod not found. Refresh the list.",
        "Nieprawidłowa ścieżka w pliku wersji.":"Invalid path in the version file.",
        "Sprawdź katalog modów.":"Check the mods directory.",
        "Sprawdź katalog profilu.":"Check the profile directory."
    })
    function english(text) {
        if (!text) return ""
        if (translations[text]) return translations[text]
        if (text.startsWith("Zapisano limit ")) return "RAM limit saved • "+text.split(" ")[2]+" GB"
        if (text.startsWith("Zalogowano jako ")) return text.replace("Zalogowano jako ","Signed in as ")
            .replace("Nie zapisano konta. Sprawdź systemowy magazyn kluczy.","Account not saved. Check your system keyring.")
            .replace("Microsoft nie udostępnił automatycznego odnawiania.","Microsoft did not allow automatic refresh.")
        if (text.startsWith("Utworzono profil ")) return text.replace("Utworzono profil ","Created profile ")
        if (text.includes("Sprawdzono zasoby (")) return text.replace("Sprawdzono zasoby","Assets verified")
        if (text.endsWith(" — wysłano polecenie startu")) return text.replace(" — wysłano polecenie startu"," • Launch requested")
        if (text.endsWith(" — błąd uruchamiania")) return text.replace(" — błąd uruchamiania"," • Launch failed")
        if (text.startsWith("Dodano mody (")) return text.replace("Dodano mody","Mods added").replace("zmiana przy następnym starcie.","effective on next launch.")
        if (text.startsWith("Dodano ")) return text.replace("Dodano ","Added ").replace("zmiana przy następnym starcie.","effective on next launch.")
        return text.replace(/^Błąd sumy SHA-512 pliku /,"SHA-512 mismatch for ")
                   .replace(/^Sprawdź pliki moda /,"Check the mod files for ")
                   .replace(/^Nieprawidłowa suma kontrolna pliku /,"Invalid file checksum for ")
                   .replace(/^Zainstaluj Javę (.*) i ustaw JAVA_HOME\./,"Install Java $1 and set JAVA_HOME.")
                   .replace(/^Błąd podczas sprawdzania Javy\. /,"Java check failed. ")
                   .replace(/^Mod wymaga Fabric Loader (.*)\. Ten profil ma wersję /,"Mod requires Fabric Loader $1. This profile uses ")
                   .replace(/^Mod wymaga Minecraft (.*)\. Wybrany profil ma wersję /,"Mod requires Minecraft $1. This profile uses ")
                   .replace(/^Sprawdzam zasoby/,"Checking assets")
                   .replace(/^Sprawdzam Javę (\d+) z klientem Minecraft/,"Checking Java $1 and Minecraft")
                   .replace(/^Przygotowuję Javę (\d+) i Minecraft/,"Preparing Java $1 and Minecraft")
                   .replace(/^Uruchamiam Minecraft/,"Launching Minecraft")
                   .replace(/^Minecraft zakończył działanie. Sprawdź /,"Minecraft exited. Check ")
                   .replace(/^Pobieram /,"Downloading ")
                   .replace(/^Nie udało się pobrać (.*)\. Sprawdź połączenie i spróbuj ponownie\./,"Could not download $1. Check your connection and retry.")
                   .replace(/^Najpierw dodaj wymagane mody/,"Add required mods first")
                   .replace(/^Najpierw wyłącz /,"Disable first • ")
                   .replace(/^Mod (.+) jest już aktywny w tym profilu\./,"Mod $1 is already active in this profile.")
                   .replace(/^Konflikt modów (.+) i (.+)\./,"Mod conflict between $1 and $2.")
                   .replace(/^Brak połączenia z (.+)\. Sprawdź internet i spróbuj ponownie\./,"Cannot connect to $1. Check your connection and retry.")
                   .replace(/^Błąd logowania w /,"Sign-in failed at ")
                   .replace(/^Nie udało się wykonać operacji (.*)\. Sprawdź pliki i spróbuj ponownie\./,"Operation failed $1. Check the files and retry.")
    }
}
