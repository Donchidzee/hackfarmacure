import SwiftUI

extension Article {
    static let all = [spotting, screenReading, officialLists, verdicts]

    static let spotting = Article(
        id: "spotting",
        title: "How to Spot an Illegal Online Pharmacy",
        summary: "Four checks anyone can do before buying medicine online.",
        barTitle: "Spotting Illegal Pharmacies",
        art: ArticleArt(symbolName: "magnifyingglass", colors: [.mint, .green]),
        introduction: [
            .paragraph("Buying medicine online is easy, but buying it safely takes a closer look. In Italy, 69% of people surveyed have bought a medicine online, yet only 43% of illegal ads are recognized as illegal."),
        ],
        sections: [
            ArticleSection(heading: "Look for the EU Logo", blocks: [
                .paragraph("Every pharmacy allowed to sell online in Italy shows a common EU logo with the Italian flag. Tap it: it should open the Ministry of Health's page with that seller's name. If it opens anything else, or nothing at all, don't buy."),
            ]),
            ArticleSection(heading: "No Prescription Medicines Online", blocks: [
                .paragraph("In Italy, websites can sell only medicines that don't need a prescription. If a site offers a prescription medicine, it's illegal, however professional it looks."),
            ]),
            ArticleSection(heading: "Watch for Warning Signs", blocks: [
                .paragraph("Be careful with an offer that:"),
                .list([
                    "Promises a medicine without a prescription.",
                    "Asks you to order in a chat, like WhatsApp or Telegram.",
                    "Wants payment in crypto or gift cards.",
                    "Promises anonymous or discreet shipping.",
                ]),
            ]),
            ArticleSection(heading: "Ask a Person", blocks: [
                .paragraph("If something doesn't feel right, ask your pharmacist or doctor. They can tell you where to find what you need, safely. In an emergency, call 112."),
                .resource(title: "AIFA Resources", link: .aifa),
            ]),
        ]
    )

    static let screenReading = Article(
        id: "screen-reading",
        title: "How FarmaCure Reads Your Screen",
        summary: "What it looks at, when, and why nothing leaves your iPhone.",
        barTitle: "About Screen Reading",
        art: ArticleArt(symbolName: "iphone", colors: [.cyan, .blue]),
        introduction: [
            .paragraph("When protection is on, FarmaCure looks at your screen the way you do, so it can spot a medicine offer in any app: a browser, Instagram, TikTok or WhatsApp."),
        ],
        sections: [
            ArticleSection(heading: "What It Looks At", blocks: [
                .paragraph("Your iPhone shares the screen with FarmaCure only after you allow it, and shows a red indicator at the top of the screen while it does."),
                .paragraph("About every second and a half, FarmaCure reads the words on screen. It doesn't keep the picture: each one is gone as soon as it's read."),
            ]),
            ArticleSection(heading: "Everything Stays on Your iPhone", blocks: [
                .paragraph("Your iPhone reads the words itself, with Apple's text recognition, and checks them itself too. FarmaCure never:"),
                .list([
                    "Sends what's on your screen to a server.",
                    "Keeps a picture of your screen.",
                    "Asks you to create an account.",
                ]),
                .paragraph("Only the warnings are saved, on your iPhone, so you can look at them later."),
            ]),
            ArticleSection(heading: "Turning It Off", blocks: [
                .paragraph("Tap Turn Off Protection, or tap the red indicator at the top of the screen and stop sharing. FarmaCure stops reading right away."),
            ]),
        ]
    )

    static let officialLists = Article(
        id: "official-lists",
        title: "Where the Official Lists Come From",
        summary: "The public data behind every verdict, and how up to date it is.",
        barTitle: "About the Official Lists",
        art: ArticleArt(symbolName: "building.columns", colors: [.yellow, .orange]),
        introduction: [
            .paragraph("FarmaCure doesn't guess. Every verdict comes from lists published by Italian authorities, and the app carries them with it, so checks work even without a connection."),
        ],
        sections: [
            ArticleSection(heading: "Medicines From AIFA", blocks: [
                .paragraph("AIFA, the Italian Medicines Agency, publishes every authorized medicine pack and whether it needs a prescription. FarmaCure carries from that list:"),
                .list([
                    "\(OfficialLists.bundled.brands.count.formatted()) medicines.",
                    "\(OfficialLists.bundled.ingredients.count.formatted()) active ingredients.",
                ]),
                .link(ArticleLink(title: "AIFA Open Data", url: URL(string: "https://www.aifa.gov.it/it/open-data")!)),
            ]),
            ArticleSection(heading: "Sellers From the Ministry of Health", blocks: [
                .paragraph("The Ministry of Health keeps the list of pharmacies and shops allowed to sell medicines online. This version includes the \(OfficialLists.bundled.sellers.count.formatted()) sellers authorized in Puglia, from the region's open data. The full national list comes next."),
                .resource(title: "Ministry of Health", link: .ministry),
            ]),
            ArticleSection(heading: "Names You'll See", blocks: [
                .paragraph("FarmaCure names a medicine by its active ingredient, the substance that makes it work, never by its brand."),
            ]),
            ArticleSection(heading: "How Up to Date It Is", blocks: [
                .paragraph("The lists in this version were downloaded on November 30, 2026, and are updated with each new version of the app."),
            ]),
        ]
    )

    static let verdicts = Article(
        id: "verdicts",
        title: "How a Verdict Is Decided",
        summary: "The simple rules that tell a legal seller from an illegal one.",
        barTitle: "About Verdicts",
        art: ArticleArt(symbolName: "checkmark.shield", colors: [.purple, .pink]),
        introduction: [
            .paragraph("Apple Intelligence reads the screen on your iPhone to spot shops and ads that sell medicine, and who sells. Then a few simple questions, answered only by the official lists, decide the verdict."),
        ],
        sections: [
            ArticleSection(heading: "Does It Need a Prescription?", blocks: [
                .paragraph("If a page sells a medicine that needs a prescription, the verdict is Illegal Sale in Italy, on any website."),
            ]),
            ArticleSection(heading: "Is the Seller on the List?", blocks: [
                .paragraph("If the site, page or account is on the Ministry of Health's list, the verdict is Authorized Seller. If it sells medicine but isn't on the list, or doesn't say who sells, the verdict is Illegal Seller: only sellers on the list can sell medicine online in Italy."),
            ]),
            ArticleSection(heading: "Is the Address a Copy?", blocks: [
                .paragraph("Fake shops often copy a real pharmacy's address with a small change. FarmaCure spots:"),
                .list([
                    "An extra word added to a real address.",
                    "A different ending, like .com instead of .it.",
                    "One or two letters changed.",
                    "A real address hidden inside a longer one.",
                ]),
            ]),
            ArticleSection(heading: "Words That Need Context", blocks: [
                .paragraph("Some brand names are also everyday words. FarmaCure counts them only next to a dose, a form like tablets, or a medical word, so a song or a sports team doesn't raise a warning."),
            ]),
            ArticleSection(heading: "A Person Has the Last Word", blocks: [
                .paragraph("FarmaCure tells you what the official lists say, and it never gives medical advice. If you're not sure, ask your pharmacist or doctor. In an emergency, call 112."),
            ]),
        ]
    )
}

private extension ArticleLink {
    static let aifa = ArticleLink(title: "Website", url: URL(string: "https://www.aifa.gov.it/it/web/guest/contrasto-al-crimine-farmaceutico")!)
    static let ministry = ArticleLink(title: "Website", url: URL(string: "https://www.salute.gov.it/new/it/tema/farmacie/autorizzazione-alla-vendita-line/")!)
}
