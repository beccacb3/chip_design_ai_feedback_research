module tb_REQ_PIPELINE_CONTROL;

    // Parameters
    localparam CLK_PERIOD = 10;
    localparam NUM_PIPELINE_STAGES = 3; // Adjust based on DUT's actual pipeline stages

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // Instantiate the DUT
    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0

        // Release reset
        #(CLK_PERIOD) rst = 0;

        // Test pipeline advance
        enable = 1;
        #(CLK_PERIOD); // Allow time for enable to take effect
        if (dut.count !== 1) 
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance failed");

        // Test pipeline near complete
        #(CLK_PERIOD); // Allow time for the pipeline to advance
        if (dut.count !== 2) 
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete failed");

        // Test pipeline complete
        #(CLK_PERIOD); // Allow time for the pipeline to complete
        if (dut.count !== NUM_PIPELINE_STAGES) 
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete failed");

        // Check ready signal asserted
        #(CLK_PERIOD); // Allow time for ready signal to settle
        if (!ready) 
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted failed");

        // Disable the pipeline
        enable = 0;
        #(CLK_PERIOD); // Allow time for disable to take effect
        if (dut.count !== NUM_PIPELINE_STAGES) 
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_disabled failed");

        // Check ready signal deasserted
        #(CLK_PERIOD); // Allow time for ready signal to settle
        if (ready) 
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_deasserted failed");

        // Finish test
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end

endmodule
