module tb_REQ_STEP_SIZE_LOOKUP;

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

    // DUT instance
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

    // Step size lookup table
    localparam [15:0] step_size_table [0:88] = {
        // Fill with actual step sizes for indices 0 to 88
        16'd7, 16'd8, 16'd9, 16'd10, 16'd11, 16'd12, 16'd13, 16'd14, 16'd15,
        // ... (fill in the rest)
        16'd127
    };
    localparam [15:0] max_step_size = 16'd127;

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end

    // Test procedure
    initial begin
        reset = 1;
        inStateLoad = 0;
        inValid = 0;
        #10 reset = 0;

        // Test cases for step index
        test_step_index(0);          // step_index_zero
        test_step_index(88);         // step_index_max
        test_step_index(100);        // step_index_out_of_range
        test_step_index(50);         // step_index_intermediate

        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

    // Task to test step index
    task test_step_index(input logic [6:0] step_index);
        inStepIndex = step_index;
        inStateLoad = 1;
        inPredictSamp = 16'd0; // Initial predicted sample
        #10 inStateLoad = 0; // Load state

        // Wait for output to be valid
        wait(outValid);
        #1; // Ensure output is stable

        // Check expected step size
        logic [15:0] expected_step_size;
        if (step_index < 89) 
            expected_step_size = step_size_table[step_index];
        else 
            expected_step_size = max_step_size;

        if (expected_step_size !== outSamp) 
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Expected step size %0d, got %0d", expected_step_size, outSamp);
    endtask

endmodule
