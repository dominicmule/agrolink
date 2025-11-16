//
//  DemandAdFormView.swift
//  agrolink
//
//  Created by Kiro on 15/11/2025.
//

import SwiftUI
import ComposableArchitecture

struct DemandAdFormView: View {
    let store: StoreOf<RetailerFeature>
    
    var body: some View {
        WithViewStore(store, observe: { $0 }) { viewStore in
            NavigationStack {
                Form {
                    Section(header: Text("Produce Details")) {
                        Picker("Produce Type", selection: viewStore.binding(
                            get: { $0.demandAdFormState?.produceType ?? "" },
                            send: { .demandAdFormAction(.produceTypeChanged($0)) }
                        )) {
                            Text("Select...").tag("")
                            Text("Mangoes").tag("Mangoes")
                            Text("Pixies").tag("Pixies")
                        }
                        
                        TextField("Quantity (kg)", text: viewStore.binding(
                            get: { $0.demandAdFormState?.quantity ?? "" },
                            send: { .demandAdFormAction(.quantityChanged($0)) }
                        ))
                        .keyboardType(.decimalPad)
                    }
                    
                    Section(header: Text("Price Range (per kg)")) {
                        TextField("Minimum Price", text: viewStore.binding(
                            get: { $0.demandAdFormState?.minPrice ?? "" },
                            send: { .demandAdFormAction(.minPriceChanged($0)) }
                        ))
                        .keyboardType(.decimalPad)
                        
                        TextField("Maximum Price", text: viewStore.binding(
                            get: { $0.demandAdFormState?.maxPrice ?? "" },
                            send: { .demandAdFormAction(.maxPriceChanged($0)) }
                        ))
                        .keyboardType(.decimalPad)
                    }
                    
                    if let errorMessage = viewStore.demandAdFormState?.errorMessage {
                        Section {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                    
                    Section {
                        Button(action: {
                            viewStore.send(.demandAdFormAction(.submitTapped))
                        }) {
                            if viewStore.demandAdFormState?.isLoading == true {
                                HStack {
                                    Spacer()
                                    ProgressView()
                                    Spacer()
                                }
                            } else {
                                HStack {
                                    Spacer()
                                    Text("Post Demand Ad")
                                        .fontWeight(.semibold)
                                    Spacer()
                                }
                            }
                        }
                        .disabled(viewStore.demandAdFormState?.isLoading == true)
                    }
                }
                .navigationTitle("Create Demand Ad")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            viewStore.send(.dismissDemandAdForm)
                        }
                    }
                }
            }
        }
    }
}
