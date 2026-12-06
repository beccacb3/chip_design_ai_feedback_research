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

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10 time units period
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
        #10 reset = 0;

        // Test case 1: Normal output generation
        inPredictSamp = 16'h1234; // Initial predictor
        inStepIndex = 7'b0000001; // Initial step index
        inStateLoad = 1; // Load initial state
        #10 inStateLoad = 0; // Release state load

        // Provide valid input
        inPCM = 4'b0001; // Example input that should not cause overflow
        inValid = 1; // Indicate valid input
        #10 inValid = 0; // Clear valid signal

        // Wait for output to settle
        #10;
        if (outValid) begin
            // Check the output sample based on expected transformation
            if (outSamp !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected outSamp = 0x1234, got outSamp = 0x%h", outSamp);
            end
        end else begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid not asserted after valid input.");
        end

        // Test case 2: Output positive overflow
        inPredictSamp = 16'h7FFF; // Set predictor to max positive value
        inStepIndex = 7'b0000001; // Initial step index
        inStateLoad = 1; // Load initial state
        #10 inStateLoad = 0; // Release state load

        // Provide valid input that causes overflow
        inPCM = 4'b1111; // Example input that should cause overflow
        inValid = 1; // Indicate valid input
        #10 inValid = 0; // Clear valid signal

        // Wait for output to settle
        #10;
        if (outValid) begin
            // Check for saturation to maximum positive value
            if (outSamp !== MAX_POSITIVE_16BIT) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Expected outSamp = 0x7FFF, got outSamp = 0x%h", outSamp);
            end
        end else begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid not asserted after valid input.");
        end

        // End of tests
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

endmodule
