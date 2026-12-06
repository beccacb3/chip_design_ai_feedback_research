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

    // Task to send a valid input sample (only when inReady is asserted)
    task automatic send_valid_input(input [3:0] sample);
        // Wait for inReady to be asserted before sending
        int timeout;
        timeout = 0;
        while (inReady !== 1'b1 && timeout < 100) begin
            @(negedge clock);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Timeout waiting for inReady before sending valid input");
        end
        @(negedge clock);
        inPCM   <= sample;
        inValid <= 1'b1;
        @(negedge clock);
        inValid <= 1'b0;
    endtask

    // Task to wait for outValid to be asserted with timeout
    task automatic wait_for_outvalid_high(input int max_cycles);
        int count;
        count = 0;
        while (outValid !== 1'b1 && count < max_cycles) begin
            @(negedge clock);
            count = count + 1;
        end
    endtask

    // Task to wait for outValid to be deasserted with timeout
    task automatic wait_for_outvalid_low(input int max_cycles);
        int count;
        count = 0;
        while (outValid !== 1'b0 && count < max_cycles) begin
            @(negedge clock);
            count = count + 1;
        end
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

        // Load initial state to establish a known predictor state
        load_state(16'h1234, 7'h10);

        // After state load, send a valid input to produce an output
        send_valid_input(4'h5);

        // Wait for outValid to be asserted (output produced)
        wait_for_outvalid_high(50);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 1 after valid input, got %b", outValid);
        end

        // Wait for outValid to be deasserted (output consumed, predValid cleared)
        wait_for_outvalid_low(50);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 after output consumed, got %b", outValid);
        end

        // Scenario: no_valid_input
        // Now with no valid input, no reset, and no inStateLoad,
        // verify that outValid remains low (predValid is cleared)
        repeat (10) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 when no valid input, got %b at time %t", outValid, $time);
            end
            // Ensure no control signals are accidentally asserted
            if (reset !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] reset unexpectedly asserted during no-valid-input period");
            end
            if (inStateLoad !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inStateLoad unexpectedly asserted during no-valid-input period");
            end
            if (inValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inValid unexpectedly asserted during no-valid-input period");
            end
        end

        // Additional verification: send another valid input and confirm outValid
        // goes high then low again, proving the predictor valid flag toggles correctly
        send_valid_input(4'hA);

        wait_for_outvalid_high(50);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 1 after second valid input, got %b", outValid);
        end

        wait_for_outvalid_low(50);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 after second output consumed, got %b", outValid);
        end

        // Verify again that outValid stays low with no valid input
        repeat (5) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 when no valid input (second check), got %b", outValid);
            end
        end

        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end

endmodule
