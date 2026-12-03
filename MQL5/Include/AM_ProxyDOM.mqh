//+------------------------------------------------------------------+
//|                                                  AM_ProxyDOM.mqh |
//|                                  Copyright 2026, Amigo / ASAP |
//|                                        Zero-Cost Order-Flow EA   |
//+------------------------------------------------------------------+
#property copyright "Amigo / ASAP"
#property link      "https://Amigo.local"
#property strict

#include "AM_FlowQuality.mqh"
#include "AM_ActivityProfile.mqh"

//+------------------------------------------------------------------+
//| Class CAM_ProxyDOM                                               |
//| Native MQL5 Activity-at-Price Ladder & MarketBook Integration    |
//+------------------------------------------------------------------+
class CAM_ProxyDOM
  {
private:
   int                   m_depth;
   ENUM_DATA_QUALITY_TAG m_quality;

public:
                     CAM_ProxyDOM(int depth = 20)
     {
      m_depth   = depth;
      m_quality = DATA_QUALITY_PROXY;
     }

   //--- Subscribe to MarketBook if broker provides depth
   bool SubscribeBook(string symbol)
     {
      return MarketBookAdd(symbol);
     }

   //--- Unsubscribe
   bool UnsubscribeBook(string symbol)
     {
      return MarketBookRelease(symbol);
     }

   //--- Get snapshot of broker depth if available (Spec Section 30)
   bool GetBrokerDepth(string symbol, MqlBookInfo &book_array[])
     {
      bool res = MarketBookGet(symbol, book_array);
      if(!res || ArraySize(book_array) == 0)
        {
         m_quality = DATA_QUALITY_PROXY;
         return false;
        }
      m_quality = DATA_QUALITY_PROXY; // Tagged BROKER-SUPPLIED DEPTH, not central DOM
      return true;
     }

   // Build a deterministic proxy ladder from activity bins when the broker
   // does not expose MarketBook depth.  This is deliberately labelled proxy:
   // it is not presented as exchange/central-limit-order-book data.
   bool BuildProxyDepth(const MQL_FootprintBin &bins[],const int count,
                        MqlBookInfo &book_array[])
     {
      ArrayResize(book_array,0);
      if(count<=0) return false;
      int n=MathMin(count,m_depth);
      ArrayResize(book_array,n);
      for(int i=0;i<n;i++)
        {
         book_array[i].type=(bins[i].estimated_delta>=0.0 ? BOOK_TYPE_BUY : BOOK_TYPE_SELL);
         book_array[i].price=bins[i].price;
         book_array[i].volume=(long)MathMax(0.0,bins[i].observed_activity);
         book_array[i].volume_real=MathMax(0.0,bins[i].observed_activity);
        }
      m_quality=DATA_QUALITY_PROXY;
      return true;
     }

   ENUM_DATA_QUALITY_TAG GetQuality(void) const { return m_quality; }
  };

