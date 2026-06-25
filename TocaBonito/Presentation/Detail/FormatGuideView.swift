// TocaBonito/Presentation/Detail/FormatGuideView.swift
import SwiftUI

struct FormatGuideView: View {
    @Environment(ThemeProvider.self) private var theme
    struct FormatItem: Identifiable {
        let id: String
        let name: String
        let summary: String
        let detail: String
        let badgeColor: Color

        init(name: String, summary: String, detail: String, badgeColor: Color) {
            self.id = name
            self.name = name
            self.summary = summary
            self.detail = detail
            self.badgeColor = badgeColor
        }
    }

    static let sourceItems: [FormatItem] = [
        FormatItem(
            name: "BluRay",
            summary: "Melhor qualidade possivel",
            detail: "Rip direto do disco Blu-Ray. Qualidade maxima com audio lossless. Arquivos grandes (15-60GB). Ideal se voce tem boa conexao e quer a melhor experiencia.",
            badgeColor: .cyan
        ),
        FormatItem(
            name: "WEB-DL",
            summary: "Otimo custo-beneficio",
            detail: "Download direto de plataformas de streaming (Netflix, Amazon, Disney+). Qualidade excelente com tamanho moderado. Recomendado para a maioria dos casos.",
            badgeColor: .blue
        ),
        FormatItem(
            name: "WEBRip",
            summary: "Captura de streaming",
            detail: "Gravacao de tela de plataformas de streaming. Qualidade boa mas levemente inferior ao WEB-DL por ser re-codificado. Tamanho similar.",
            badgeColor: .teal
        ),
        FormatItem(
            name: "TS",
            summary: "Telecine — qualidade ruim",
            detail: "Captura feita com equipamento profissional em projecoes de cinema. Qualidade muito abaixo de fontes digitais. Geralmente disponivel antes do lancamento digital.",
            badgeColor: .orange
        ),
        FormatItem(
            name: "CAM",
            summary: "Filmado no cinema — evitar",
            detail: "Filmado com camera dentro do cinema. Pessima qualidade de video e audio. So existe para filmes que ainda nao tem versao digital. Evitar sempre que possivel.",
            badgeColor: .red
        ),
    ]

    static let codecItems: [FormatItem] = [
        FormatItem(
            name: "H264",
            summary: "Mais compativel",
            detail: "Codec universal — funciona em qualquer dispositivo sem problemas. Arquivos maiores que H265 para a mesma qualidade, mas zero risco de incompatibilidade.",
            badgeColor: .purple
        ),
        FormatItem(
            name: "H265",
            summary: "Menor tamanho, mesma qualidade",
            detail: "Codec moderno (HEVC). Reduz o tamanho em ~40% comparado ao H264 sem perder qualidade. Suportado em iPhones 6s+ e todos iPads recentes.",
            badgeColor: .purple
        ),
        FormatItem(
            name: "AV1",
            summary: "Mais novo e eficiente",
            detail: "Codec de ultima geracao. Ainda mais eficiente que H265. Suporte em iPhones 15+ e iPads com chip M1+. Arquivos menores, mas exige hardware mais recente.",
            badgeColor: .purple
        ),
    ]

    static let hdrItems: [FormatItem] = [
        FormatItem(
            name: "Dolby Vision",
            summary: "Melhor HDR — adaptativo",
            detail: "HDR dinamico premium. Ajusta brilho e cor cena-a-cena. Suportado em iPhones 12+ e Apple TV 4K. Melhor experiencia visual possivel.",
            badgeColor: Color(red: 0.8, green: 0.58, blue: 1.0)
        ),
        FormatItem(
            name: "HDR10+",
            summary: "Dinamico — rival do Dolby Vision",
            detail: "HDR dinamico open-source. Tambem ajusta por cena. Menos comum em conteudo Apple, mas qualidade equivalente ao Dolby Vision.",
            badgeColor: Color(red: 0.8, green: 0.58, blue: 1.0)
        ),
        FormatItem(
            name: "HDR10",
            summary: "Estatico — mais comum",
            detail: "HDR basico com metadados estaticos (mesma configuracao para o filme inteiro). Amplamente suportado. Boa melhora sobre SDR.",
            badgeColor: Color(red: 0.8, green: 0.58, blue: 1.0)
        ),
        FormatItem(
            name: "HDR",
            summary: "Generico — tipo nao especificado",
            detail: "O release nao especifica qual formato HDR. Geralmente e HDR10. Indica que o conteudo tem faixa dinamica estendida, mas sem detalhes do formato exato.",
            badgeColor: Color(red: 0.8, green: 0.58, blue: 1.0)
        ),
    ]

    var body: some View {
        List {
            Section {
                ForEach(Self.sourceItems) { item in
                    formatRow(item)
                }
            } header: {
                Text("Sources (Origem)")
            }

            Section {
                ForEach(Self.codecItems) { item in
                    formatRow(item)
                }
            } header: {
                Text("Codecs (Compressao)")
            }

            Section {
                ForEach(Self.hdrItems) { item in
                    formatRow(item)
                }
            } header: {
                Text("HDR (Faixa Dinamica)")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(theme.colors.background)
        .navigationTitle("Guia de Formatos")
        .navigationBarTitleDisplayMode(.large)
    }

    private func formatRow(_ item: FormatItem) -> some View {
        DisclosureGroup {
            Text(item.detail)
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
                .padding(.top, TocaBonitoTheme.Spacing.xs)
        } label: {
            HStack(spacing: TocaBonitoTheme.Spacing.sm) {
                Text(item.name)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(item.badgeColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(item.badgeColor.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 4))

                Text(item.summary)
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(theme.colors.textSecondary)
            }
        }
        .listRowBackground(theme.colors.surfaceElevated)
    }
}
