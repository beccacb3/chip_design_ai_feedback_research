module tb_REQ_LOAD_AND_START;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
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

    // Test: new_data_available
    task test_new_data_available();
        // Prepare data
        TD = 9'b101010101; // Example data
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS is low
        if (SS !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low when DAV is high.");
        
        // Wait for DUT to process DAV
        #(CLK_PERIOD); 

        // Check if FRE is asserted
        if (FRE !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted when data is loaded.");

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Test: load_with_read_bit
    task test_load_with_read_bit();
        // Prepare data with read bit
        TD = 9'b101010101; // Example data with read bit
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for DUT to process DAV
        #(CLK_PERIOD); 

        // Check if FRE is asserted and the read bit is captured
        if (FRE !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted after loading data.");
        if (RD !== TD[7:0]) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] RD should match TD[7:0] after loading.");

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Test: load_with_write_bit
    task test_load_with_write_bit();
        // Prepare data with write bit
        TD = 9'b001010101; // Example data with write bit
        DAV = 1; // Assert DAV
        #(CLK_PERIOD); // Wait for one clock cycle

        // Wait for DUT to process DAV
        #(CLK_PERIOD); 

        // Check if FRE is asserted and the write bit is captured
        if (FRE !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be asserted after loading data.");
        if (RD !== TD[7:0]) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] RD should match TD[7:0] after loading.");

        // Reset for next test
        DAV = 0;
        #(CLK_PERIOD);
    endtask

    // Test: idle_without_data
    task test_idle_without_data();
        // Ensure DAV is low
        DAV = 0;
        #(CLK_PERIOD); // Wait for one clock cycle

        // Check if SS remains high and FRE is not asserted
        if (SS !== 1) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high when no data is available.");
        if (FRE !== 0) 
            $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should not be asserted when no data is available.");
    endtask

endmodule
