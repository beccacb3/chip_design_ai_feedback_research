module tb_REQ_STEP_SIZE_LOOKUP;

    // Parameters
    localparam STEP_SIZE_TABLE [0:88] = '{ 7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 96, 105, 115, 126, 137, 149, 162, 176, 191, 207, 224, 242, 261, 281, 302, 324, 348, 373, 399, 426, 454, 483, 513, 544, 576, 609, 643, 678, 714, 751, 789, 828, 868, 909, 951, 994, 1038, 1083, 1129, 1176, 1224, 1273, 1323, 1374, 1426, 1480, 1535, 1591, 1648, 1706, 1765, 1825, 1886, 1948, 2011, 2075, 2140, 2206, 2273, 2341, 2410, 2480, 2551, 2623, 2696, 2770, 2845, 2921, 2998, 3076, 3155, 3235, 3316, 3398, 3481, 3565, 3650, 3736, 3823, 3911, 4000 };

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
        forever #5 clock = ~clock; // 10 time units period
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        #10 reset = 0; // Release reset

        // Test step_index_zero
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary initial value
        inStepIndex = 7'h00; // Step index 0
        #10 inStateLoad = 0; inValid = 1; inPCM = 4'h0; // Valid input
        #10 inValid = 0; // End of valid input
        #10 if (dut.stepSize !== STEP_SIZE_TABLE[0]) 
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Expected step size %0d, got %0d", STEP_SIZE_TABLE[0], dut.stepSize);

        // Test step_index_max
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary initial value
        inStepIndex = 7'h57; // Step index 87 (max valid index)
        #10 inStateLoad = 0; inValid = 1; inPCM = 4'h0; // Valid input
        #10 inValid = 0; // End of valid input
        #10 if (dut.stepSize !== STEP_SIZE_TABLE[87]) 
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Expected step size %0d, got %0d", STEP_SIZE_TABLE[87], dut.stepSize);

        // Test step_index_out_of_range
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary initial value
        inStepIndex = 7'h58; // Step index 88 (out of range)
        #10 inStateLoad = 0; inValid = 1; inPCM = 4'h0; // Valid input
        #10 inValid = 0; // End of valid input
        #10 if (dut.stepSize !== STEP_SIZE_TABLE[88]) 
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Expected step size %0d, got %0d", STEP_SIZE_TABLE[88], dut.stepSize);

        // Test step_index_intermediate
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary initial value
        inStepIndex = 7'h3C; // Step index 60 (intermediate)
        #10 inStateLoad = 0; inValid = 1; inPCM = 4'h0; // Valid input
        #10 inValid = 0; // End of valid input
        #10 if (dut.stepSize !== STEP_SIZE_TABLE[60]) 
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Expected step size %0d, got %0d", STEP_SIZE_TABLE[60], dut.stepSize);

        // All tests passed
        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

endmodule
