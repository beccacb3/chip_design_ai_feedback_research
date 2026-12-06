module tb_REQ_OUTPUT_GENERATION;

    // Parameters
    localparam MAX_POSITIVE_16BIT = 16'h7FFF;
    localparam MAX_NEGATIVE_16BIT = 16'h8000;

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

    // Clock Generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10 time units clock period
    end

    // Test Procedure
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Release reset
        #10 reset = 0;

        // Test Case 1: Output Positive Overflow
        test_output_positive_overflow();

        // Test Case 2: Output Normal
        test_output_normal();

        // End simulation
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

    // Task for testing output positive overflow
    task test_output_positive_overflow;
        begin
            // Load initial state
            inPredictSamp = MAX_POSITIVE_16BIT; // Set to max positive
            inStepIndex = 7'b0000000; // Initial step index
            inStateLoad = 1; // Load state
            #10 inStateLoad = 0; // Release load

            // Provide valid input that causes overflow
            inPCM = 4'b1111; // Example input that should cause overflow
            inValid = 1; // Indicate valid input
            #10; // Wait for output to settle
            inValid = 0; // Clear valid signal

            // Wait for output to settle
            #10;

            // Check output
            if (outValid) begin
                if (outSamp !== MAX_POSITIVE_16BIT) begin
                    $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected output to be saturated to MAX_POSITIVE_16BIT");
                end
            end else begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output not valid after processing positive overflow case");
            end
        end
    endtask

    // Task for testing output normal case
    task test_output_normal;
        begin
            // Load initial state
            inPredictSamp = 16'h0001; // Set to a normal value
            inStepIndex = 7'b0000001; // Initial step index
            inStateLoad = 1; // Load state
            #10 inStateLoad = 0; // Release load

            // Provide valid input that does not cause overflow
            inPCM = 4'b0001; // Example input that does not cause overflow
            inValid = 1; // Indicate valid input
            #10; // Wait for output to settle
            inValid = 0; // Clear valid signal

            // Wait for output to settle
            #10;

            // Check output
            if (outValid) begin
                if (outSamp !== (inPredictSamp + 1)) begin
                    $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected output to be inPredictSamp + 1");
                end
            end else begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output not valid after processing normal case");
            end
        end
    endtask

endmodule
