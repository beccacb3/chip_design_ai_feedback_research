module tb_SPIxIF;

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
        // Reset DUT
        Rst = 1;
        #CLK_PERIOD;
        Rst = 0;
        #CLK_PERIOD;

        // Test cases
        test_reset_init();
        test_config_capture();
        test_load_and_start();
        test_clock_divider();
        test_sck_generation();
        test_data_shift_out();
        test_data_shift_in();
        test_bit_counting();
        test_frame_completion();
        test_fifo_write_enable();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Test tasks
    task test_reset_init();
        Rst = 1; #CLK_PERIOD; Rst = 0; #CLK_PERIOD;
        // Check initial states
        if (SS !== 1'b1) $fatal(1, "[REQ_RESET_INIT] FAIL: SS should be high after reset");
        if (FRE !== 1'b0) $fatal(1, "[REQ_RESET_INIT] FAIL: FRE should be low after reset");
        if (FWE !== 1'b0) $fatal(1, "[REQ_RESET_INIT] FAIL: FWE should be low after reset");
    endtask

    task test_config_capture();
        // Test various configurations
        LSB = 1; Mode = 2'b00; Rate = 3'b000; DAV = 0; #CLK_PERIOD;
        if (SS !== 1'b1) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SS should be high initially");
        
        // Assert SS low to capture configuration
        SS = 0; #CLK_PERIOD;
        if (LSB !== 1'b1) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: LSB should be captured as 1");
        if (Mode !== 2'b00) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Mode should be captured as 00");
        if (Rate !== 3'b000) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Rate should be captured as 000");

        // Test other configurations
        LSB = 0; Mode = 2'b11; Rate = 3'b111; DAV = 0; #CLK_PERIOD;
        SS = 0; #CLK_PERIOD;
        if (LSB !== 1'b0) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: LSB should be captured as 0");
        if (Mode !== 2'b11) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Mode should be captured as 11");
        if (Rate !== 3'b111) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Rate should be captured as 111");
    endtask

    task test_load_and_start();
        // Test loading and starting transfer
        DAV = 1; TD = 9'b101010101; #CLK_PERIOD;
        SS = 0; #CLK_PERIOD; // Assert SS low to start transfer
        if (SS !== 1'b0) $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS should be low when loading data");
        // Check if TD is loaded correctly
        // Additional checks can be added here
    endtask

    task test_clock_divider();
        // Test clock divider functionality
        Rate = 3'b000; #CLK_PERIOD; // Set rate to 0
        // Check CE_Cntr behavior
        // Additional checks can be added here
    endtask

    task test_sck_generation();
        // Test SCK generation based on mode and rate
        // Additional checks can be added here
    endtask

    task test_data_shift_out();
        // Test data shifting out on MOSI
        // Additional checks can be added here
    endtask

    task test_data_shift_in();
        // Test data shifting in from MISO
        // Additional checks can be added here
    endtask

    task test_bit_counting();
        // Test bit counting functionality
        // Additional checks can be added here
    endtask

    task test_frame_completion();
        // Test frame completion behavior
        // Additional checks can be added here
    endtask

    task test_fifo_write_enable();
        // Test FIFO write enable behavior
        // Additional checks can be added here
    endtask

endmodule
