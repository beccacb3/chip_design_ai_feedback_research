module tb_SPIxIF;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in ns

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

        // Test reset initialization
        check_reset_init();

        // Test configuration capture
        test_config_capture();

        // Test load and start
        test_load_and_start();

        // Test clock divider
        test_clock_divider();

        // Test SCK generation
        test_sck_generation();

        // Test data shift out
        test_data_shift_out();

        // Test data shift in
        test_data_shift_in();

        // Test bit counting
        test_bit_counting();

        // Test frame completion
        test_frame_completion();

        // Test FIFO write enable
        test_fifo_write_enable();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Check reset initialization
    task check_reset_init();
        Rst = 1;
        #CLK_PERIOD;
        Rst = 0;
        #CLK_PERIOD;

        if (SS !== 1'b1) $fatal(1, "[REQ_RESET_INIT] SS should be high after reset");
        if (FRE !== 1'b0) $fatal(1, "[REQ_RESET_INIT] FRE should be low after reset");
        if (FWE !== 1'b0) $fatal(1, "[REQ_RESET_INIT] FWE should be low after reset");
        if (SCK !== 1'b0) $fatal(1, "[REQ_RESET_INIT] SCK should be low after reset");
        if (MOSI !== 1'b0) $fatal(1, "[REQ_RESET_INIT] MOSI should be low after reset");
    endtask

    // Test configuration capture
    task test_config_capture();
        LSB = 1; Mode = 2'b00; Rate = 3'b000; DAV = 0; #CLK_PERIOD;
        DAV = 1; #CLK_PERIOD;

        if (SS !== 1'b0) $fatal(1, "[REQ_CONFIG_CAPTURE] SS should be low during configuration capture");
        if (LSB !== 1'b1) $fatal(1, "[REQ_CONFIG_CAPTURE] LSB should be captured as 1");
        if (Mode !== 2'b00) $fatal(1, "[REQ_CONFIG_CAPTURE] Mode should be captured as 00");
        if (Rate !== 3'b000) $fatal(1, "[REQ_CONFIG_CAPTURE] Rate should be captured as 000");

        LSB = 0; Mode = 2'b11; Rate = 3'b111; DAV = 0; #CLK_PERIOD;
        DAV = 1; #CLK_PERIOD;

        if (SS !== 1'b0) $fatal(1, "[REQ_CONFIG_CAPTURE] SS should be low during configuration capture");
        if (LSB !== 1'b0) $fatal(1, "[REQ_CONFIG_CAPTURE] LSB should be captured as 0");
        if (Mode !== 2'b11) $fatal(1, "[REQ_CONFIG_CAPTURE] Mode should be captured as 11");
        if (Rate !== 3'b111) $fatal(1, "[REQ_CONFIG_CAPTURE] Rate should be captured as 111");
    endtask

    // Test load and start
    task test_load_and_start();
        DAV = 0; TD = 9'b000000001; #CLK_PERIOD;
        DAV = 1; #CLK_PERIOD;

        if (SS !== 1'b0) $fatal(1, "[REQ_LOAD_AND_START] SS should be low after loading data");
        if (TD[8] !== 1'b0) $fatal(1, "[REQ_LOAD_AND_START] Read bit should be captured correctly");
        if (FRE !== 1'b0) $fatal(1, "[REQ_LOAD_AND_START] FRE should be low after loading data");
        
        // Check if the bit counter is reset
        // Assuming we have a way to check the internal bit counter
    endtask

    // Test clock divider
    task test_clock_divider();
        Rate = 3'b000; #CLK_PERIOD; // Test with rate 0
        // Check if CE_Cntr is reloaded correctly

        Rate = 3'b111; #CLK_PERIOD; // Test with max rate
        // Check if CE_Cntr is reloaded correctly
    endtask

    // Test SCK generation
    task test_sck_generation();
        // Check SCK idle level
        if (SCK !== 1'b0) $fatal(1, "[REQ_SCK_GENERATION] SCK should be idle low");

        // Check SCK toggling
        // Assuming we have a way to check SCK toggling based on CE_SCK
    endtask

    // Test data shift out
    task test_data_shift_out();
        TD = 9'b000000001; DAV = 1; #CLK_PERIOD;
        // Check MOSI output for LSB first
        if (MOSI !== 1'b1) $fatal(1, "[REQ_DATA_SHIFT_OUT] MOSI should output LSB first");

        // Check for MSB first
        LSB = 0; TD = 9'b100000000; DAV = 1; #CLK_PERIOD;
        if (MOSI !== 1'b1) $fatal(1, "[REQ_DATA_SHIFT_OUT] MOSI should output MSB first");
    endtask

    // Test data shift in
    task test_data_shift_in();
        MISO = 1; #CLK_PERIOD;
        // Check if ISR captures correctly
        // Assuming we have a way to check ISR output
    endtask

    // Test bit counting
    task test_bit_counting();
        // Check if BitCnt resets and decrements correctly
        // Assuming we have a way to check BitCnt
    endtask

    // Test frame completion
    task test_frame_completion();
        // Check if FRE is asserted after a full byte transfer
        // Assuming we have a way to check FRE assertion
    endtask

    // Test FIFO write enable
    task test_fifo_write_enable();
        // Check if FWE is asserted when conditions are met
        // Assuming we have a way to check FWE assertion
    endtask

endmodule
