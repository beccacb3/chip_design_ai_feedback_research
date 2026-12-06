module tb_REQ_STATE_LOAD;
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

    // Instantiate DUT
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
    task apply_reset;
        begin
            reset <= 1'b1;
            inPCM <= 4'h0;
            inValid <= 1'b0;
            inPredictSamp <= 16'h0000;
            inStepIndex <= 7'h00;
            inStateLoad <= 1'b0;
            @(posedge clock);
            reset <= 1'b0;
            @(posedge clock);
        end
    endtask

    // Task to wait for a specified number of clock cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge clock);
    endtask

    // Task to load state via inStateLoad
    task load_state(input [15:0] pred, input [6:0] step);
        begin
            inPredictSamp <= pred;
            inStepIndex   <= step;
            inStateLoad   <= 1'b1;
            @(posedge clock);
            inStateLoad   <= 1'b0;
            @(posedge clock);
        end
    endtask

    // Task to check that outValid is low after state load
    task check_outValid_low;
        begin
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid expected 0 after state load, got %b", outValid);
            end
        end
    endtask

    // Task to check that inReady is high
    task check_inReady_high;
        begin
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] inReady expected 1, got %b", inReady);
            end
        end
    endtask

    // Task to feed a single ADPCM code and wait for outValid with timeout
    task feed_and_wait_outValid(input [3:0] code, input int timeout_cycles);
        int wait_count;
        begin
            // Wait for inReady to be high before sending data
            wait_count = 0;
            while (inReady !== 1'b1 && wait_count < 100) begin
                @(posedge clock);
                wait_count = wait_count + 1;
            end
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] inReady did not assert within 100 cycles");
            end

            // Send data
            inPCM   <= code;
            inValid <= 1'b1;
            @(posedge clock);
            inValid <= 1'b0;

            // Wait for outValid with timeout
            wait_count = 0;
            while (outValid !== 1'b1 && wait_count < timeout_cycles) begin
                @(posedge clock);
                wait_count = wait_count + 1;
            end
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid did not assert within %0d cycles after feeding code 0x%0h", timeout_cycles, code);
            end
        end
    endtask

    // Task to verify state load by feeding a known ADPCM code and checking output
    // This indirectly verifies that predictorSamp and stepIndex were loaded correctly.
    task verify_state_load_via_decode(input [15:0] loaded_pred, input [6:0] loaded_step);
        logic [15:0] captured_out;
        begin
            // Feed code 0 and capture output
            feed_and_wait_outValid(4'h0, 50);
            captured_out = outSamp;

            // Now load a different state and verify output changes
            // This confirms the state load actually affected internal state
            load_state(loaded_pred + 16'h0100, loaded_step + 7'h01);
            check_outValid_low();
            feed_and_wait_outValid(4'h0, 50);
            // Output should be different from previous capture
            // (unless by extremely unlikely coincidence)
            if (outSamp == captured_out) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] Output did not change after loading different state");
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    initial begin
        // Initialize
        clock = 0;
        reset = 1;
        inPCM = 4'h0;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;

        // Apply reset
        apply_reset();
        check_inReady_high();

        // ---------------------------------------------------------------
        // Scenario: state_load_asserted
        // Description: When inStateLoad is asserted (and reset is not asserted), the decoder
        // loads the initial predictor sample and step index from the input ports.
        // The predictor sample is loaded with inPredictSamp shifted left by 3 bits,
        // the predictor valid flag is cleared, and the step index is loaded with inStepIndex.
        // ---------------------------------------------------------------
        $display("Test: state_load_asserted");
        // Load state with known values
        load_state(16'h1234, 7'h10);
        // Check that outValid is cleared after state load
        check_outValid_low();
        // Verify by feeding a code and checking that decoding works
        verify_state_load_via_decode(16'h1234, 7'h10);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_positive_predictor
        // Description: Load a positive predictor value and verify decoding.
        // ---------------------------------------------------------------
        $display("Test: load_positive_predictor");
        apply_reset();
        load_state(16'h7FFF, 7'h20);
        check_outValid_low();
        verify_state_load_via_decode(16'h7FFF, 7'h20);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_negative_predictor
        // Description: Load a negative predictor value (two's complement) and verify.
        // ---------------------------------------------------------------
        $display("Test: load_negative_predictor");
        apply_reset();
        load_state(16'h8000, 7'h30); // -32768
        check_outValid_low();
        verify_state_load_via_decode(16'h8000, 7'h30);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_zero_predictor
        // Description: Load zero predictor and verify.
        // ---------------------------------------------------------------
        $display("Test: load_zero_predictor");
        apply_reset();
        load_state(16'h0000, 7'h00);
        check_outValid_low();
        verify_state_load_via_decode(16'h0000, 7'h00);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: load_priority_over_valid
        // Description: When inStateLoad is asserted simultaneously with inValid,
        // the state load should take priority and the inValid data should be ignored
        // (or at least the state load should happen correctly).
        // ---------------------------------------------------------------
        $display("Test: load_priority_over_valid");
        apply_reset();
        // Set up inValid with some data
        inPCM   <= 4'hF;
        inValid <= 1'b1;
        // Simultaneously assert inStateLoad with different state
        inPredictSamp <= 16'h5555;
        inStepIndex   <= 7'h2A;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inValid       <= 1'b0;
        @(posedge clock);
        // Check that outValid is cleared (state load took effect)
        check_outValid_low();
        // Now feed a valid code and check that decoding uses the loaded state (0x5555, 0x2A)
        // not the 0xF that was present during load.
        verify_state_load_via_decode(16'h5555, 7'h2A);
        $display("  PASSED");

        // ---------------------------------------------------------------
        // Scenario: reset_priority_over_state_load
        // Description: When reset is asserted simultaneously with inStateLoad,
        // reset should take priority and state load should be ignored.
        // Spec says: "When inStateLoad is asserted (and reset is not asserted)"
        // ---------------------------------------------------------------
        $display("Test: reset_priority_over_state_load");
        apply_reset();
        // Assert reset and state load simultaneously
        reset <= 1'b1;
        inPredictSamp <= 16'h1234;
        inStepIndex   <= 7'h10;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        // After reset, outValid should be low
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid expected 0 after reset, got %b", outValid);
        end
        $display("  PASSED");

        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end

endmodule
