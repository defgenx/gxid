-module(gxid_ffi).

-export([next/0]).

-define(KEY, gxid_state).

%% Returns the parts of a new id: {Seconds, MachineId, Pid, Counter}.
next() ->
    {Counter, MachineId, Pid} = state(),
    Count = atomics:add_get(Counter, 1, 1) band 16#FFFFFF,
    {erlang:system_time(second), MachineId, Pid, Count}.

state() ->
    case persistent_term:get(?KEY, undefined) of
        undefined -> init();
        State -> State
    end.

%% The lock keeps processes racing on the first id from creating two counters.
init() ->
    global:trans(
        {?KEY, self()},
        fun() ->
            case persistent_term:get(?KEY, undefined) of
                undefined ->
                    State = {counter(), machine_id(), pid()},
                    persistent_term:put(?KEY, State),
                    State;
                State ->
                    State
            end
        end,
        [node()]
    ).

counter() ->
    Counter = atomics:new(1, [{signed, false}]),
    atomics:put(Counter, 1, rand:uniform(16#1000000) - 1),
    Counter.

machine_id() ->
    <<MachineId:24, _/bits>> = erlang:md5(net_adm:localhost()),
    MachineId.

pid() ->
    list_to_integer(os:getpid()) band 16#FFFF.
