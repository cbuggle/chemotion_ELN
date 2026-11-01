# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User do
  let(:user) { build(:user) }

  describe '#jti_auth_token' do
    subject(:token) { user.jti_auth_token }

    let(:generated_at) { Time.zone.local(2026, 10, 13, 12) }
    let(:decoded_token) { JWT.decode(token, Rails.application.secrets.secret_key_base) }
    let(:payload) { decoded_token.first }
    let(:header) { decoded_token.second }

    before do
      travel_to(generated_at)
      user.save!
    end

    it 'contains the user id' do
      expect(payload['sub']).to eq(user.id)
    end

    it 'contains the user JTI' do
      expect(payload['jti']).to eq(user.jti)
    end

    it 'expires after one day' do
      expect(payload['exp']).to eq(1.day.from_now.to_i)
    end

    it 'uses HS256' do
      expect(header['alg']).to eq('HS256')
    end

    it 'cannot be decoded after its expiration' do
      generated_token = token
      travel_to(generated_at + 1.day + 1.second)

      expect do
        JWT.decode(generated_token, Rails.application.secrets.secret_key_base)
      end.to raise_error(JWT::ExpiredSignature)
    end
  end
end
