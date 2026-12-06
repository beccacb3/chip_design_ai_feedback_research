module tb_REQ_RESET;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        // Test reset behavior
        reset_asserted();
        reset_with_enable();
        reset_without_enable();
        
        $display("PASS: [REQ_RESET]");
        $finish;
    end

    // Task to check reset asserted
    task reset_asserted();
        // Assert reset
        rst = 1;
        enable = 0;
        #CLK_PERIOD; // Wait for one clock cycle

        // Check outputs
        if (out !== 64'b0) 
            $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset asserted");
        if (ready !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset asserted");

        // Deassert reset
        rst = 0;
        #CLK_PERIOD; // Wait for one clock cycle
    endtask

    // Task to check reset with enable
    task reset_with_enable();
        // Assert reset
        rst = 1;
        enable = 1; // Enable while reset is asserted
        #CLK_PERIOD; // Wait for one clock cycle

        // Check outputs
        if (out !== 64'b0) 
            $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset with enable asserted");
        if (ready !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset with enable asserted");

        // Deassert reset
        rst = 0;
        #CLK_PERIOD; // Wait for one clock cycle
    endtask

    // Task to check reset without enable
    task reset_without_enable();
        // Assert reset
        rst = 1;
        enable = 0; // Disable while reset is asserted
        #CLK_PERIOD; // Wait for one clock cycle

        // Check outputs
        if (out !== 64'b0) 
            $fatal(1, "FAIL: [REQ_RESET] Output not zero after reset without enable asserted");
        if (ready !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET] Ready signal not low after reset without enable asserted");

        // Deassert reset
        rst = 0;
        #CLK_PERIOD; // Wait for one clock cycle
    endtask

endmodule
