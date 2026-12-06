module tb_REQ_DATA_SHIFT_OUT;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    wire FRE;
    reg FWE;
    wire [7:0] RD;
    wire SS;
    wire SCK;
    wire MOSI;
    reg MISO;

    // Instantiate the DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        LSB = 0; // Default to MSB first
        Mode = 2'b00; // Default mode
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        FWE = 0;
        MISO = 0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test cases
        lsb_first_shift();
        msb_first_shift();
        mosi_lsb_output();
        mosi_msb_output();
        mosi_lsb_zero();
        mosi_msb_zero();

        // End simulation
        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end

    // Task for LSB first shift
    task lsb_first_shift();
        LSB = 1; // Set LSB first
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on first bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on second bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on third bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on fourth bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on fifth bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on sixth bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on seventh bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] LSB first shift failed on eighth bit");
    endtask

    // Task for MSB first shift
    task msb_first_shift();
        LSB = 0; // Set MSB first
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on first bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on second bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on third bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on fourth bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on fifth bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on sixth bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on seventh bit");
        #(CLK_PERIOD);
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MSB first shift failed on eighth bit");
    endtask

    // Task for MOSI LSB output
    task mosi_lsb_output();
        LSB = 1; // Set LSB first
        TD = 9'b000000001; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI LSB output failed");
    endtask

    // Task for MOSI MSB output
    task mosi_msb_output();
        LSB = 0; // Set MSB first
        TD = 9'b100000000; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b1) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI MSB output failed");
    endtask

    // Task for MOSI LSB zero
    task mosi_lsb_zero();
        LSB = 1; // Set LSB first
        TD = 9'b000000000; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI LSB zero failed");
    endtask

    // Task for MOSI MSB zero
    task mosi_msb_zero();
        LSB = 0; // Set MSB first
        TD = 9'b000000000; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV after one clock

        // Wait for FRE to be asserted
        wait(FRE);
        // Check MOSI output
        if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI MSB zero failed");
    endtask

endmodule
