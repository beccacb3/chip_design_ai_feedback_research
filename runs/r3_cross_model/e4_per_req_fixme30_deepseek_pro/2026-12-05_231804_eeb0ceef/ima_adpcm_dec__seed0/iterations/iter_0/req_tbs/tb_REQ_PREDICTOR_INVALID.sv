module tb_REQ_PREDICTOR_INVALID;

    // DUT signals
    logic        clock;
    logic        reset;
    logic [3:0]  inPCM;
    logic        inValid;
    logic        inReady;
    logic [15:0] inPredictSamp;
    logic [6:0]  inStepIndex;
    logic        inStateLoad;
    logic [15:0] outSamp;
    logic        outValid;

    // DUT instantiation
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
        @(negedge clock);
        reset <= 1'b1;
        @(negedge clock);
        reset <= 1'b0;
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step);
        @(negedge clock);
        inPredictSamp <= pred;
        inStepIndex   <= step;
        inStateLoad   <= 1'b1;
        @(negedge clock);
        inStateLoad   <= 1'b0;
    endtask

    // Task to send a valid input sample
    task automatic send_valid_input(input [3:0] sample);
        @(negedge clock);
        inPCM   <= sample;
        inValid <= 1'b1;
        @(negedge clock);
        inValid <= 1'b0;
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clock         = 1'b0;
        reset         = 1'b0;
        inPCM         = 4'h0;
        inValid       = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b0;

        // Apply reset
        apply_reset();

        // Load initial state to ensure predictor is valid
        load_state(16'h1234, 7'h10);

        // After state load, send a valid input to set predValid
        send_valid_input(4'h5);

        // Wait for output to be produced (outValid should go high)
        wait_cycles(2);

        // Now we have a valid predictor state.
        // Scenario: no_valid_input
        // When no valid input is present and neither reset nor inStateLoad is asserted,
        // the predictor valid flag (predValid) should be cleared.
        // We verify this by checking that outValid goes low after the initial valid output
        // and stays low when no new valid input is provided.

        // Wait a few cycles with no valid input, no reset, no state load
        wait_cycles(3);

        // Check that outValid is low, indicating predValid is cleared
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 when no valid input, got %b", outValid);
        end

        // Additional check: ensure that after a valid input, outValid goes high,
        // then goes low again when no further valid input is provided.
        send_valid_input(4'hA);
        wait_cycles(2);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 1 after valid input, got %b", outValid);
        end

        wait_cycles(3);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 after valid output consumed, got %b", outValid);
        end

        // Verify that reset does not affect this specific check (predValid cleared without reset)
        // but we must ensure reset is not asserted during the no-valid-input period.
        // Already covered above.

        // Verify that inStateLoad is not asserted during the no-valid-input period.
        // Already covered above.

        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end

endmodule
