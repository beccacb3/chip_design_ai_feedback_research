module tb_REQ_LOAD_AND_START;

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
        .FRE(FRE),
        .TD(TD),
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
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        FWE = 0;
        MISO = 0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again to ensure initialization

        // Test scenarios
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();

        // End of tests
        $display("PASS: [REQ_LOAD_AND_START]");
        $finish;
    end

    // Task to test new data available
    task test_new_data_available();
        // Prepare data
        TD = 9'b101010101; // Example data
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted low
        if (SS !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high.");

        // Check if FRE is asserted
        if (FRE !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded.");

        // Check if FWE is asserted
        if (FWE !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet.");

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test load with read bit
    task test_load_with_read_bit();
        // Prepare data with read bit
        TD = 9'b101010110; // Last bit indicates read operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted low
        if (SS !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high.");

        // Check if FRE is asserted
        if (FRE !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded.");

        // Check if FWE is asserted
        if (FWE !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet.");

        // Check if RdEn is set correctly (assuming it is captured in the DUT)
        if (dut.RdEn !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] RdEn should be set for read operation.");

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test load with write bit
    task test_load_with_write_bit();
        // Prepare data with write bit
        TD = 9'b101010100; // Last bit indicates write operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted low
        if (SS !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high.");

        // Check if FRE is asserted
        if (FRE !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded.");

        // Check if FWE is asserted
        if (FWE !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet.");

        // Check if RdEn is set correctly (assuming it is captured in the DUT)
        if (dut.RdEn !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] RdEn should not be set for write operation.");

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Task to test idle without data
    task test_idle_without_data();
        // Ensure DAV is low
        DAV = 0;
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS remains high
        if (SS !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when DAV is low.");

        // Check if FRE is not asserted
        if (FRE !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should not be asserted when idle.");

        // Check if FWE is not asserted
        if (FWE !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted when idle.");
    endtask

endmodule
