export interface StudioEvent<
  TPayload = unknown,
> {

  id: string;

  type: string;

  timestamp: number;

  source: string;

  payload: TPayload;

}

export interface EventSubscription {

  id: string;

  eventType: string;

}

export interface EventState {

  publishing: boolean;

  subscriptions: EventSubscription[];

}
