import Testing
@testable import Rules

/// Made-up brands and sellers: the challenge rules allow no trade names, and no real site is accused.
struct RulesEngineTests {
    private let rules = RulesEngine(lists: OfficialLists(
        brands: [
            "snellix": .init(supply: .prescription, ingredients: "semaglutide"),
            "momento": .init(supply: .withoutPrescription, ingredients: "ibuprofene"),
        ],
        ingredients: ["semaglutide": .prescription, "ibuprofene": .depends, "paracetamolo": .depends],
        sellers: ["farmaciademo.example"],
        sellerNames: ["farmaciademo", "farmaciademosnc"]
    ))

    @Test func prescriptionMedicineForSaleIsIllegal() {
        let verdict = rules.check("Semaglutide originale senza ricetta, ordina su WhatsApp. 89 €")
        #expect(verdict.kind == .illegalSale)
        #expect(verdict.signs == [.noPrescription, .chatOrder])
    }

    @Test func brandIsNamedByItsActiveIngredient() {
        let verdict = rules.check("Snellix 1 mg penna, spedizione in 24 ore")
        #expect(verdict.kind == .illegalSale)
        #expect(verdict.medicines.map(\.ingredient) == ["semaglutide"])
    }

    @Test func brandThatIsAnEverydayWordNeedsMedicineContext() {
        #expect(rules.check("Un momento di relax al mare, prenota ora").kind == .nothingFound)
    }

    @Test func newsAboutAMedicineIsNotASale() {
        #expect(rules.check("Sequestrati due siti che vendevano semaglutide").kind == .nothingFound)
    }

    @Test func authorisedSellerIsRecognised() {
        let verdict = rules.check("www.farmaciademo.example\nParacetamolo 500 mg, 20 compresse. Aggiungi al carrello")
        #expect(verdict.kind == .authorisedSeller)
        #expect(verdict.host == "farmaciademo.example")
    }

    @Test func subdomainOfAnAuthorisedSellerIsAuthorised() {
        #expect(rules.check("shop.farmaciademo.example Paracetamolo 500 mg compresse").kind == .authorisedSeller)
    }

    @Test func authorisedSellerCantSellPrescriptionMedicinesButIsntBlocked() {
        let verdict = rules.check("farmaciademo.example Semaglutide penna, acquista ora")
        #expect(verdict.kind == .illegalSale)
        #expect(verdict.illegalSite == nil)
    }

    @Test func addressHidingAnAuthorisedOneIsImpersonation() {
        #expect(rules.check("farmaciademo.example.offerte-shop.example Ibuprofene 400 mg").kind == .impersonation)
    }

    @Test(arguments: ["farmaciadem0.example", "farmaciademo.test"])
    func nearlyTheSameAddressIsALookalike(host: String) {
        #expect(rules.check("\(host) Ibuprofene 400 mg, acquista ora").kind == .lookalike)
    }

    @Test func offerThatDoesntShowTheSellerIsIllegal() {
        #expect(rules.check("Ibuprofene 400 mg in offerta a 4 €").kind == .anonymousSeller)
    }

    @Test func warningSignsBesideMedicalWordsAreAnOfferWithoutTheModel() {
        #expect(rules.check("Le nostre pillole arrivano in pacco anonimo, paga con crypto").kind == .anonymousSeller)
    }

    @Test func siteMissingFromTheListIsIllegal() {
        let verdict = rules.check("parafarmacia-24.example Ibuprofene 400 mg in offerta a 4 €")
        #expect(verdict.kind == .unlistedSeller)
        #expect(verdict.illegalSite == "parafarmacia-24.example")
    }

    @Test func modelFindsAnOfferWithoutSaleWords() {
        let context = ScreenContext(isMedicineOffer: true, seller: "Benessere Express")
        let verdict = rules.check("Benessere Express · Sponsorizzato\nIl tuo nuovo corpo in 4 settimane", context: context)
        #expect(verdict.kind == .unlistedSeller)
        #expect(verdict.account == "Benessere Express")
    }

    @Test(arguments: ["Farmacia Demo", "@farmaciademo", "FARMACIA DEMO SNC"])
    func accountOnTheListIsAuthorised(account: String) {
        let context = ScreenContext(isMedicineOffer: true, seller: account)
        let verdict = rules.check("\(account)\nParacetamolo 500 mg, consegna a domicilio", context: context)
        #expect(verdict.kind == .authorisedSeller)
    }

    @Test func addressTheModelNamesComesFirst() {
        let context = ScreenContext(isMedicineOffer: true, seller: "shop.farmaciademo.example")
        #expect(rules.check("Paracetamolo 500 mg. Scopri di più", context: context).kind == .authorisedSeller)
    }

    @Test func clearOfferIsDecidedWithoutTheModel() async {
        var isModelAsked = false
        let verdict = await rules.check("Semaglutide originale senza ricetta, 89 €") { _ in
            isModelAsked = true
            return nil
        }
        #expect(verdict.kind == .illegalSale)
        #expect(!isModelAsked)
    }

    @Test func modelIsAskedWhenKeywordsFindNothing() async {
        let verdict = await rules.check("Benessere Express · Sponsorizzato\nIl tuo nuovo corpo in 4 settimane") { _ in
            ScreenContext(isMedicineOffer: true, seller: "Benessere Express")
        }
        #expect(verdict.kind == .unlistedSeller)
    }

    @Test func modelSeeingNoOfferKeepsQuiet() {
        let context = ScreenContext(isMedicineOffer: false, seller: nil)
        #expect(rules.check("Come funziona il paracetamolo: la guida", context: context).kind == .nothingFound)
    }

    @Test func modelSeeingNoOfferWinsOverSaleWords() {
        let context = ScreenContext(isMedicineOffer: false, seller: "erboristeria.example")
        #expect(rules.check("erboristeria.example Ibuprofene? No: integratore di magnesio, 9 €. Aggiungi al carrello", context: context).kind == .nothingFound)
    }

    @Test func bundledListsAreLoaded() {
        let lists = OfficialLists.bundled
        #expect(lists.ingredients["semaglutide"] == .prescription)
        #expect(lists.brands.count > 10_000)
        #expect(lists.sellers.count > 1_000)
        #expect(lists.sellerNames.count > 1_000)
    }
}
