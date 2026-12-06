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
    wire FWE;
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
        LSB = 0;
        Mode = 2'b00; // Default mode
        Rate = 3'b000; // Default rate
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test scenarios
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();

        // End simulation
        $display("PASS: [REQ_LOAD_AND_START]");
        $finish;
    end

    // Test new data available scenario
    task test_new_data_available();
        // Prepare data
        TD = 9'b000000001; // Example data
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted (low)
        if (SS !== 1'b0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high.");

        // Wait for DUT to process
        #(CLK_PERIOD); 

        // Check if FRE is asserted
        if (FRE !== 1'b1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded.");

        // Check if FWE is asserted
        if (FWE !== 1'b0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted yet.");

        // Reset signals
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle
    endtask

    // Test load with read bit scenario
    task test_load_with_read_bit();
        // Prepare data
        TD = 9'b100000001; // Read operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted (low)
        if (SS !== 1'b0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high.");

        // Wait for DUT to process
        #(CLK_PERIOD); 

        // Check if FRE is asserted
        if (FRE !== 1'b1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded.");

        // Check if read enable is asserted
        if (dut.RdEn !== 1'b1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] RdEn should be asserted for read operation.");

        // Reset signals
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle
    endtask

    // Test load with write bit scenario
    task test_load_with_write_bit();
        // Prepare data
        TD = 9'b000000001; // Write operation
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is asserted (low)
        if (SS !== 1'b0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high.");

        // Wait for DUT to process
        #(CLK_PERIOD); 

        // Check if FRE is asserted
        if (FRE !== 1'b1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded.");

        // Check if read enable is not asserted
        if (dut.RdEn !== 1'b0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] RdEn should not be asserted for write operation.");

        // Reset signals
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle
    endtask

    // Test idle without data scenario
    task test_idle_without_data();
        // Ensure DAV is low
        DAV = 0; // Deassert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS remains high
        if (SS !== 1'b1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when DAV is low.");

        // Check if FRE is not asserted
        if (FRE !== 1'b0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should not be asserted when idle.");

        // Check if FWE is not asserted
        if (FWE !== 1'b0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should not be asserted when idle.");
    endtask

endmodule
