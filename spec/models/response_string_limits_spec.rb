require 'spec_helper'
require 'json'

# Response models must accept stored data longer than the API's write limits.
# Plaid can send original names over 140 characters; with the limit on the read model, one such
# transaction raised ArgumentError and failed the whole list call.
# scripts/relax-response-constraints.rb removes these limits when the SDK is generated.
describe 'string limits on response models' do
  let(:long) { 'X' * 300 }

  def transaction(id, **overrides)
    {
      id: id, date: '2026-12-01', amount: '-1.00', currency: 'usd', to_base: 1.0,
      recurring_id: nil, payee: 'Payee', original_name: 'ORIGINAL', category_id: nil,
      notes: nil, status: 'reviewed', is_pending: false,
      created_at: '2026-12-01T00:00:00.000Z', updated_at: '2026-12-01T00:00:00.000Z',
      split_parent_id: nil, is_split_parent: false, is_group_parent: false, group_parent_id: nil,
      manual_account_id: nil, plaid_account_id: 7, tag_ids: [], source: 'plaid', external_id: nil
    }.merge(overrides)
  end

  it 'lists a batch of transactions when one original_name is over 140 characters' do
    api_client = LunchMoney::ApiClient.new
    body = { transactions: [transaction(1), transaction(2, original_name: long)], has_more: false }.to_json
    stub_httpx_response(api_client, status: 200, body: body, headers: { 'Content-Type' => 'application/json' })

    result = LunchMoney::TransactionsBulkApi.new(api_client).get_all_transactions

    expect(result.transactions.map(&:original_name)).to eq(['ORIGINAL', long])
  end

  it 'parses payee, notes, external_id and split children over the write limits' do
    child = transaction(3, split_parent_id: 1, payee: long, original_name: long, notes: long, external_id: long)
    parsed = LunchMoney::TransactionObject.build_from_hash(
      transaction(1, is_split_parent: true, payee: long, notes: long, external_id: long, children: [child])
    )

    expect(parsed.payee).to eq(long)
    expect(parsed.notes).to eq(long)
    expect(parsed.external_id).to eq(long)
    expect(parsed.children.first.original_name).to eq(long)
  end

  it 'keeps the limits on write-only request models' do
    expect { LunchMoney::UpdateTransactionObject.new(original_name: long) }
      .to raise_error(ArgumentError, /original_name/)
  end
end
