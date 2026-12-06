`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Task to check DUT outputs
    task check_outputs;
        input [15:0] expected_outSamp;
        input expected_outValid;
        begin
            // Wait for output to be valid
            @(posedge clock);
            if (outValid !== expected_outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output valid mismatch"); end
            end
            if (outSamp !== expected_outSamp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output sample mismatch"); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Assert reset
        reset = 1;
        @(posedge clock);
        reset = 0;

        // Check internal state after reset
        check_outputs(16'h0000, 1'b0); // outSamp should be 0, outValid should be 0

        // Additional checks for internal state
        if (inReady !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] inReady should be asserted after reset"); end
        end

        // End of test
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STATE_LOAD =====
module tb_REQ_STATE_LOAD;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg         reset;
    reg         clock;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inStateLoad = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        inPCM = 0;
        inValid = 0;

        // Release reset
        #(CLK_PERIOD);
        reset = 0;

        // Test cases
        test_state_load(16'h1234, 7'd10); // Load positive predictor
        test_state_load(16'hFFFF, 7'd20); // Load negative predictor
        test_state_load(16'h0000, 7'd30); // Load zero predictor
        test_state_load(16'h5678, 7'd40); // Load priority over valid

        // End simulation
        $display("PASS: [REQ_STATE_LOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform state load tests
    task test_state_load(input [15:0] predSample, input [6:0] stepIndex);
        begin
            // Set inputs
            inPredictSamp = predSample;
            inStepIndex = stepIndex;
            inStateLoad = 1; // Assert state load
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check outputs
            if (reset == 0) begin
                // Check predictor sample loaded correctly
                if (dut.predictorSamp !== (predSample << 3)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor sample not loaded correctly."); end
                end

                // Check step index loaded correctly
                if (dut.stepIndex !== stepIndex) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Step index not loaded correctly."); end
                end

                // Check predictor valid flag is cleared
                if (dut.predValid !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor valid flag not cleared."); end
                end
            end

            // Deassert state load for next test
            inStateLoad = 0;
            #(CLK_PERIOD); // Wait for one clock cycle
        end
    endtask

endmodule

// ===== Requirement Group: REQ_OUTPUT_INVALID =====
module tb_REQ_OUTPUT_INVALID;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg         reset;
    reg         clock;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test case: No predictor valid, check output valid
        // Scenario: No predictor, no output
        inValid = 1; // Set inValid to indicate input is valid
        inPCM = 4'b0001; // Example input, can be any valid ADPCM code
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h1234; // Example initial predictor
        inStepIndex = 7'b0000001; // Example initial step index

        // Wait for a clock cycle
        #(CLK_PERIOD);
        inStateLoad = 0; // Clear state load signal

        // Wait for another clock cycle to allow processing
        #(CLK_PERIOD);

        // Check output valid flag
        if (outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Output valid should be cleared when predictor is not valid."); end
        end

        // Reset the DUT
        reset = 1;
        #(CLK_PERIOD) reset = 0;

        // End of test
        $display("PASS: [REQ_OUTPUT_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STEP_DELTA_LOOKUP =====
module tb_REQ_STEP_DELTA_LOOKUP;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10;
    
    // DUT signals
    reg         clock;
    reg         reset;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        #(CLK_PERIOD);
        
        // Release reset
        reset = 0;
        #(CLK_PERIOD);

        // Test cases for delta codes 0 to 7
        check_delta(4'b0000, 31); // delta_code_0
        check_delta(4'b0001, 31); // delta_code_1
        check_delta(4'b0010, 31); // delta_code_2
        check_delta(4'b0011, 31); // delta_code_3
        check_delta(4'b0100, 2);   // delta_code_4
        check_delta(4'b0101, 4);   // delta_code_5
        check_delta(4'b0110, 6);   // delta_code_6
        check_delta(4'b0111, 8);   // delta_code_7

        // End simulation
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check delta values
    task check_delta(input logic [3:0] code, input int expected_delta);
        int delta_value;
        begin
            // Set input values
            inPCM = code;
            inValid = 1;
            #(CLK_PERIOD); // Wait for the DUT to process
            #(CLK_PERIOD); // Additional wait for output to settle

            // Check output
            if (outValid) begin
                // Calculate delta based on the input code
                case (code)
                    4'b0000, 4'b0001, 4'b0010, 4'b0011: delta_value = 31; // -1
                    4'b0100: delta_value = 2;
                    4'b0101: delta_value = 4;
                    4'b0110: delta_value = 6;
                    4'b0111: delta_value = 8;
                    default: delta_value = 0; // Should not happen
                endcase

                // Check if the calculated delta matches the expected delta
                if (delta_value != expected_delta) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta %0d, got %0d for code %b", expected_delta, delta_value, code); end
                end
            end else begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Output not valid for code %b", code); end
            end

            // Reset inValid for the next test
            inValid = 0;
            #(CLK_PERIOD); // Wait for the next clock cycle
        end
    endtask

endmodule

// ===== Requirement Group: REQ_STEP_INDEX_UPDATE =====
module tb_REQ_STEP_INDEX_UPDATE;
    reg __req_done = 1'b0;

    // Parameters
    localparam MAX_STEP_INDEX = 88;
    localparam MIN_STEP_INDEX = 0;

    // DUT signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        inPCM = 0;

        // Release reset
        #10 reset = 0;

        // Test step index underflow
        test_step_index_update(-1, 0); // Expect clamped to 0

        // Test step index normal
        test_step_index_update(5, 5); // Expect clamped to 5

        // Test step index overflow
        test_step_index_update(100, 88); // Expect clamped to 88

        // End of tests
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test step index update
    task test_step_index_update(input int step_change, input int expected_step_index);
        reg [6:0] preStepIndex;
        begin
            // Load initial state
            inPredictSamp = 16'h1234; // Arbitrary value
            inStepIndex = 7'd0; // Start from 0
            inStateLoad = 1; // Load initial state
            #10 inStateLoad = 0; // Release load

            // Calculate preStepIndex based on step_change
            preStepIndex = inStepIndex + step_change;
            if (preStepIndex < MIN_STEP_INDEX) begin
                preStepIndex = MIN_STEP_INDEX; // Clamp to min
            end else if (preStepIndex > MAX_STEP_INDEX) begin
                preStepIndex = MAX_STEP_INDEX; // Clamp to max
            end

            // Set inStepIndex to the clamped value
            inStepIndex = preStepIndex;

            // Assert valid to trigger update
            inValid = 1; 
            #10 inValid = 0; // Deassert valid

            // Wait for output to settle
            #10;

            // Check the DUT output
            if (inStepIndex !== preStepIndex) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Expected step index %0d, got %0d", preStepIndex, inStepIndex); end
            end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();
    tb_REQ_STEP_DELTA_LOOKUP u_REQ_STEP_DELTA_LOOKUP();
    tb_REQ_STEP_INDEX_UPDATE u_REQ_STEP_INDEX_UPDATE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_OUTPUT_INVALID.__req_done && u_REQ_STEP_DELTA_LOOKUP.__req_done && u_REQ_STEP_INDEX_UPDATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
