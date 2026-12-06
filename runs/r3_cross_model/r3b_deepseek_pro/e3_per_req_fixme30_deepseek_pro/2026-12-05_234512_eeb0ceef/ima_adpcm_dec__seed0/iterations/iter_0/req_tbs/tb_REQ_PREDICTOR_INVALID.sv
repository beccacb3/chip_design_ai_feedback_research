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

    // Internal state tracking
    logic pred_valid_expected;

    // Task to apply reset
    task apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        inStateLoad <= 1'b0;
        pred_valid_expected = 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state via inStateLoad
    task load_state(input [15:0] pred, input [6:0] step);
        inPredictSamp <= pred;
        inStepIndex <= step;
        inStateLoad <= 1'b1;
        @(posedge clock);
        inStateLoad <= 1'b0;
        // After state load, predValid should become 1
        pred_valid_expected = 1'b1;
        @(posedge clock);
    endtask

    // Task to provide a valid input sample
    task send_valid_input(input [3:0] sample);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= sample;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        // After valid input, predValid should be 1
        pred_valid_expected = 1'b1;
        @(posedge clock);
    endtask

    // Task to provide a cycle with no valid input
    task send_no_valid_input();
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        // After a cycle with no valid input, predValid should be 0
        pred_valid_expected = 1'b0;
    endtask

    // Check predValid indirectly through outValid behavior
    // The specification states: predValid indicates when predictor sample
    // has been updated and is valid for generating an output sample.
    // When predValid is cleared, no new output should be generated.
    // We can observe outValid: if predValid is 0, outValid should be 0
    // after the pipeline delay (1 cycle for output generation).
    task check_pred_valid_cleared();
        // After a cycle with no valid input, predValid should be 0
        // This means outValid should be 0 in the next cycle
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid expected 0 when predValid is cleared, got %b", outValid);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;
        pred_valid_expected = 1'b0;

        // Apply reset
        repeat(2) @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // Test 1: After reset, no valid input -> predValid should be 0
        $display("Test 1: After reset, check predValid is cleared");
        send_no_valid_input();
        check_pred_valid_cleared();

        // Test 2: Load state, then no valid input -> predValid should be cleared
        $display("Test 2: After state load, then no valid input");
        load_state(16'h1234, 7'h10);
        // Now predValid is 1, send no valid input
        send_no_valid_input();
        check_pred_valid_cleared();

        // Test 3: Send valid input, then no valid input -> predValid should be cleared
        $display("Test 3: After valid input, then no valid input");
        load_state(16'h5678, 7'h20);
        send_valid_input(4'h5);
        // Now predValid is 1, send no valid input
        send_no_valid_input();
        check_pred_valid_cleared();

        // Test 4: Multiple cycles of no valid input
        $display("Test 4: Multiple cycles of no valid input");
        load_state(16'h0ABC, 7'h30);
        send_valid_input(4'hA);
        // Multiple no-valid cycles
        repeat(3) begin
            send_no_valid_input();
            check_pred_valid_cleared();
        end

        // Test 5: No valid input when neither reset nor inStateLoad is asserted
        // This is the core scenario: no_valid_input
        $display("Test 5: Core scenario - no_valid_input");
        // First establish a known state with predValid=1
        load_state(16'h4000, 7'h15);
        send_valid_input(4'h8);
        // Now ensure reset=0, inStateLoad=0, inValid=0
        reset <= 1'b0;
        inStateLoad <= 1'b0;
        inValid <= 1'b0;
        @(posedge clock);
        pred_valid_expected = 1'b0;
        check_pred_valid_cleared();

        // Test 6: Verify that predValid stays 0 across multiple cycles
        $display("Test 6: predValid stays 0 across multiple idle cycles");
        repeat(5) begin
            inValid <= 1'b0;
            inStateLoad <= 1'b0;
            reset <= 1'b0;
            @(posedge clock);
            pred_valid_expected = 1'b0;
            check_pred_valid_cleared();
        end

        // Test 7: After reset deassertion, no valid input
        $display("Test 7: After reset deassertion, no valid input");
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
        // Now no valid input
        send_no_valid_input();
        check_pred_valid_cleared();

        // All tests passed
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end

endmodule
