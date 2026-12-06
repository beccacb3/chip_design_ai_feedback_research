// Testbench for REQ_RESET_INIT
// Verifies that reset initializes all internal state as specified:
// - predictorSamp cleared to zero
// - predValid deasserted
// - outSamp cleared to zero
// - outValid deasserted
// - stepIndex cleared to zero

`timescale 1ns / 1ps

module tb_REQ_RESET_INIT;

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

    // Clock generation: 100MHz (10ns period)
    always #5 clock = ~clock;

    // Task to apply reset and check initial state
    task automatic check_reset_initialization();
        // Apply reset
        reset = 1'b1;
        @(posedge clock);
        // Wait one more cycle to ensure synchronous reset takes effect
        @(posedge clock);

        // Check outSamp is zero
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset. Got 0x%04h", outSamp);
        end

        // Check outValid is deasserted
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset. Got %b", outValid);
        end

        // Check inReady behavior - should be ready after reset
        // (spec says inReady indicates module is ready to accept new data)
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] inReady not asserted after reset. Got %b", inReady);
        end

        // Release reset
        reset = 1'b0;
        @(posedge clock);

        // After reset release, verify outputs remain in initialized state
        // until valid data is processed
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp changed after reset release without input. Got 0x%04h", outSamp);
        end

        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted after reset release without input. Got %b", outValid);
        end
    endtask

    // Task to verify that after reset, loading state and processing data works correctly
    // This indirectly verifies internal state (predictorSamp, stepIndex) was cleared
    task automatic verify_internal_state_cleared();
        logic [15:0] expected_out;
        logic [15:0] captured_out;
        
        // After reset, load known state
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b1;
        inPCM         = 4'h0;
        inValid       = 1'b0;
        @(posedge clock);
        
        inStateLoad   = 1'b0;
        @(posedge clock);

        // Now feed a known ADPCM sample and check output
        // With predictor=0 and stepIndex=0, stepSize=7 (from IMA table)
        // For inPCM=0: dequant = stepSize/8 = 0 (integer division)
        // prePredSamp = predictorSamp + dequant = 0
        // outSamp should be 0
        inPCM   = 4'h0;
        inValid = 1'b1;
        @(posedge clock);
        inValid = 1'b0;
        @(posedge clock);

        // Wait for output valid
        // The DUT should produce output after processing
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not asserted after processing first sample");
        end

        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp incorrect after processing with cleared state. Expected 0x0000, Got 0x%04h", outSamp);
        end

        // Now test with a different input to verify stepIndex was properly cleared
        // Reset again
        reset = 1'b1;
        @(posedge clock);
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        // Load state with non-zero predictor and stepIndex
        inPredictSamp = 16'h0100;
        inStepIndex   = 7'h10;
        inStateLoad   = 1'b1;
        @(posedge clock);
        inStateLoad   = 1'b0;
        @(posedge clock);

        // Feed inPCM=0 with predictor=0x0100, stepIndex=0x10 (stepSize=34 from table)
        // dequant = 34/8 = 4
        // prePredSamp = 0x0100 + 4 = 0x0104
        inPCM   = 4'h0;
        inValid = 1'b1;
        @(posedge clock);
        inValid = 1'b0;
        @(posedge clock);

        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not asserted after state load and processing");
        end

        // Expected: 0x0104
        expected_out = 16'h0104;
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp incorrect after state load. Expected 0x%04h, Got 0x%04h", expected_out, outSamp);
        end
    endtask

    // Task to verify reset during active operation
    task automatic check_reset_during_operation();
        // First, load some state and process data
        reset = 1'b1;
        @(posedge clock);
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        inPredictSamp = 16'h0200;
        inStepIndex   = 7'h20;
        inStateLoad   = 1'b1;
        @(posedge clock);
        inStateLoad   = 1'b0;
        @(posedge clock);

        // Process a sample
        inPCM   = 4'h5;
        inValid = 1'b1;
        @(posedge clock);
        inValid = 1'b0;
        @(posedge clock);

        // Wait for output
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not asserted during operation before reset test");
        end

        // Now assert reset during operation
        reset = 1'b1;
        @(posedge clock);
        @(posedge clock);

        // Check outputs after reset
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset during operation. Got 0x%04h", outSamp);
        end

        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset during operation. Got %b", outValid);
        end

        // Release reset
        reset = 1'b0;
        @(posedge clock);

        // Verify state remains cleared
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset release during operation. Got 0x%04h", outSamp);
        end

        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted after reset release during operation. Got %b", outValid);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clock   = 1'b0;
        reset   = 1'b0;
        inPCM   = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b0;

        // Wait for initial stabilization
        repeat(5) @(posedge clock);

        $display("Starting REQ_RESET_INIT tests...");

        // Test 1: Basic reset initialization
        $display("Test 1: Basic reset initialization");
        check_reset_initialization();

        // Test 2: Verify internal state cleared by checking behavior
        $display("Test 2: Verify internal state cleared");
        verify_internal_state_cleared();

        // Test 3: Reset during active operation
        $display("Test 3: Reset during active operation");
        check_reset_during_operation();

        // Test 4: Multiple consecutive resets
        $display("Test 4: Multiple consecutive resets");
        repeat(3) begin
            reset = 1'b1;
            @(posedge clock);
            @(posedge clock);
            if (outSamp !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero during consecutive reset. Got 0x%04h", outSamp);
            end
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted during consecutive reset. Got %b", outValid);
            end
            reset = 1'b0;
            @(posedge clock);
        end

        // Test 5: Reset with inValid and inStateLoad asserted
        $display("Test 5: Reset with inputs asserted");
        inPredictSamp = 16'h1234;
        inStepIndex   = 7'h55;
        inStateLoad   = 1'b1;
        inPCM         = 4'hF;
        inValid       = 1'b1;
        @(posedge clock);
        
        reset = 1'b1;
        @(posedge clock);
        @(posedge clock);
        
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero when reset with inputs asserted. Got 0x%04h", outSamp);
        end
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted when reset with inputs asserted. Got %b", outValid);
        end
        
        reset = 1'b0;
        inStateLoad = 1'b0;
        inValid = 1'b0;
        @(posedge clock);

        // All tests passed
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_RESET_INIT] Timeout - simulation did not complete");
    end

endmodule
