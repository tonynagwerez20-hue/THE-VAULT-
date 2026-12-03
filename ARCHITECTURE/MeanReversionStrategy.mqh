#ifndef AMIGO_MEANREVERSIONSTRATEGY_MQH
#define AMIGO_MEANREVERSIONSTRATEGY_MQH
// MeanReversionStrategy.mqh - Proxy-based mean-reversion strategy
// Balanced regime -> Liquidity Extreme -> Rejection -> Structural Return
// Mirrors canonical MR_Evidence (Strategy Engine.mqh): directional VWAP stretch,
// directional rejection (absorption), and divergence proxy evidence.
// Long/short symmetric.

#include <Object.mqh>
#include <Contracts header.mqh>
#include "Strategy_Framework.mqh"
#include <TickImbalanceBars.mqh>     // Baseline TIB from AMIGO_BASELINE

class MeanReversionStrategy : public Strategy {
protected:
    double  m_rsi;
    int     m_rsi_period;
    double  m_vwap;                // proxy session VWAP (typical price x tick_volume)
    double  m_dev_vwap_atr;        // ATR-normalized (close - VWAP) deviation
    bool    m_rejection_bull;      // bullish rejection of a low extension
    bool    m_rejection_bear;      // bearish rejection of a high extension
    bool    m_divergence_bull;     // bullish divergence proxy (price low not confirmed by RSI)
    bool    m_divergence_bear;     // bearish divergence proxy (price high not confirmed by RSI)
    datetime m_last_signal_time;
    double  m_oversold_threshold;  // RSI oversold level (long confirmation)
    double  m_overbought_threshold;// RSI overbought level (short confirmation)
    double  m_extreme_atr;         // liquidity-extreme threshold in ATR units
    int     m_min_confirmation_bars;

public:
    MeanReversionStrategy(const string name, const ulong magic)
        : Strategy(name, "MeanReversion", magic),
          m_rsi(0), m_rsi_period(14), m_vwap(0), m_dev_vwap_atr(0),
          m_rejection_bull(false), m_rejection_bear(false),
          m_divergence_bull(false), m_divergence_bear(false),
          m_last_signal_time(0),
          m_oversold_threshold(30.0), m_overbought_threshold(70.0),
          m_extreme_atr(2.0), m_min_confirmation_bars(3) {}

    virtual ~MeanReversionStrategy() {}

    virtual void OnTick() override {
        m_rejection_bull = m_rejection_bear = false;
        m_divergence_bull = m_divergence_bear = false;
        if (!m_initialized || !m_enabled) return;

        datetime bar_time = iTime(m_symbol, (ENUM_TIMEFRAMES)m_timeframe, 1);
        if (bar_time <= 0) return;

        MqlRates rates[];
        if (CopyRates(m_symbol, (ENUM_TIMEFRAMES)m_timeframe, 1, m_rsi_period+1, rates) != m_rsi_period+1) return;

        int rate_sz = ArraySize(rates);

        // --- RSI over close changes ---
        double gains = 0, losses = 0;
        for (int i = 1; i < rate_sz; i++) {
            double change = rates[i].close - rates[i-1].close;
            if (change > 0) gains += change;
            else losses -= change;
        }
        int n_changes = (rate_sz > 1) ? (rate_sz - 1) : 1;
        double avg_gain = gains / n_changes;
        double avg_loss = losses / n_changes;
        m_rsi = (avg_gain+avg_loss>0) ? 100.0*avg_gain/(avg_gain+avg_loss) : 50.0;

        // --- Proxy VWAP: typical price weighted by tick_volume ---
        double cum_wp = 0, cum_vol = 0;
        for (int i = 0; i < rate_sz; i++) {
            double tp = (rates[i].high + rates[i].low + rates[i].close) / 3.0;
            double vol = rates[i].tick_volume;
            if (vol > 0) { cum_wp += tp * vol; cum_vol += vol; }
        }
        m_vwap = (cum_vol > 0) ? cum_wp / cum_vol : rates[rate_sz-1].close;

        // --- ATR proxy: mean range over the period ---
        double cum_range = 0;
        for (int i = 0; i < rate_sz; i++) cum_range += (rates[i].high - rates[i].low);
        double avg_range = cum_range / rate_sz;
        m_dev_vwap_atr = (avg_range > 0) ? (rates[rate_sz-1].close - m_vwap) / avg_range : 0.0;

        double close0 = rates[rate_sz-1].close;
        double open0  = rates[rate_sz-1].open;
        double close1 = rates[rate_sz-2].close;

        // --- Liquidity extreme (price extended beyond value) ---
        bool extreme_low  = (m_dev_vwap_atr <= -m_extreme_atr);   // price extended below VWAP
        bool extreme_high = (m_dev_vwap_atr >= +m_extreme_atr);   // price extended above VWAP

        // --- Rejection / absorption: price rejects the extreme and returns toward value ---
        m_rejection_bull = extreme_low  && (close0 > open0);  // bullish close absorbs a low
        m_rejection_bear = extreme_high && (close0 < open0);  // bearish close absorbs a high

        // --- Divergence proxy: price extreme not confirmed by RSI ---
        m_divergence_bull = (close0 < close1) && (m_rsi > m_oversold_threshold) && (m_rsi < 50.0);
        m_divergence_bear = (close0 > close1) && (m_rsi < m_overbought_threshold) && (m_rsi > 50.0);
    }

    virtual bool GenerateProposal(const long snapshot_id, const string symbol, const int timeframe, TradeIntent &proposal) override {
        ZeroMemory(proposal);
        // intent_id and snapshot_id are pipeline-owned; strategy receives snapshot_id as immutable context
        proposal.schema_version = Amigo_SCHEMA_VERSION;
        proposal.strategy_version = 1;
        proposal.symbol = symbol;

        // --- Long mean-reversion (symmetric with short) ---
        // Liquidity extreme low + rejection (absorption) + confirmation (RSI oversold or bullish divergence)
        if (m_rejection_bull && (m_rsi < m_oversold_threshold || m_divergence_bull)) {
            proposal.direction = 1;
            proposal.hypothesis = HYP_MEAN_REVERSION;
            proposal.horizon = HORIZON_SCALPING;
        }
        // --- Short mean-reversion ---
        // Liquidity extreme high + rejection (absorption) + confirmation (RSI overbought or bearish divergence)
        else if (m_rejection_bear && (m_rsi > m_overbought_threshold || m_divergence_bear)) {
            proposal.direction = -1;
            proposal.hypothesis = HYP_MEAN_REVERSION;
            proposal.horizon = HORIZON_SCALPING;
        } else {
            return false;
        }

        proposal.regime = REGIME_BALANCED;

        // --- Symmetric confidence: extension magnitude + RSI distance into the reversal zone ---
        double ext = MathAbs(m_dev_vwap_atr) / m_extreme_atr;
        ext = MathMin(1.0, MathMax(0.0, ext));
        double rsi_score = 0.0;
        if (proposal.direction == 1)
            rsi_score = (m_oversold_threshold - m_rsi) / m_oversold_threshold;  // deeper oversold = higher confidence
        else
            rsi_score = (m_rsi - m_overbought_threshold) / (100.0 - m_overbought_threshold);  // deeper overbought
        rsi_score = MathMin(1.0, MathMax(0.0, rsi_score));
        proposal.confidence = MathMin(1.0, MathMax(0.0, 0.5 * ext + 0.5 * rsi_score));
        proposal.reason_codes = "MR_EXTREME_REJECTION";

        // Proposal only: geometry and execution identity belong to the caller.
        if(!m_initialized || !m_enabled || symbol!=m_symbol || timeframe!=m_timeframe ||
           !MathIsValidNumber(proposal.confidence) || proposal.confidence<0 || proposal.confidence>1)
            return false;

        return true;
    }
};

#endif
