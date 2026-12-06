module tb_spi_master;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT Signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data; // Changed to reg for inout compatibility
    reg wr;
    reg rd;
    reg [2:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;
    wire buffempty;
    wire sck;
    wire mosi;
    wire ss;
    wire senderr;
    wire charreceived;

    // Instantiate the DUT
    spi_master #(.WORD_LEN(WORD_LEN), .PRESCALLER_SIZE(PRESCALLER_SIZE)) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock Generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz clock
    end

    // Test Procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Initialize signals
        res_senderr = 0;
        wr = 0;
        rd = 0;
        lsbfirst = 0;
        mode = 2'b00;

        // Test Cases
        test_reset();
        test_write_when_empty();
        test_write_when_full();
        test_clear_error();
        test_prescaler();
        test_idle_with_data();
        test_busy_state();
        test_data_shift();
        test_word_completion();
        test_character_received();
        test_read_active();
        test_spi_clock();
        test_mosi_output();
        test_char_received();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Test Tasks
    task test_reset();
        // [REQ_01] Reset initializes all internal state
        rst = 1; #10;
        rst = 0; #10;
        if (senderr !== 0 || buffempty !== 1 || ss !== 1) 
            $fatal(1, "FAIL: Reset did not initialize internal state correctly [REQ_01]");
    endtask

    task test_write_when_empty();
        // [REQ_02] Write when input buffer is empty
        data = 8'hAA; // Example data
        wr = 1; #10;
        wr = 0; #10;
        if (senderr !== 0) 
            $fatal(1, "FAIL: Send error asserted when writing to empty buffer [REQ_02]");
    endtask

    task test_write_when_full();
        // [REQ_03] Write when input buffer is full
        data = 8'hBB; wr = 1; #10; wr = 0; #10;
        // Simulate filling the buffer
        data = 8'hCC; wr = 1; #10; wr = 0; #10; // Fill buffer
        // Attempt to write again
        data = 8'hDD; wr = 1; #10;
        if (senderr !== 1) 
            $fatal(1, "FAIL: Send error not asserted when writing to full buffer [REQ_03]");
        wr = 0; #10;
        res_senderr = 1; #10; res_senderr = 0; #10;
        if (senderr !== 0) 
            $fatal(1, "FAIL: Send error not cleared after reset [REQ_03]");
    endtask

    task test_clear_error();
        // [REQ_03] Clear error
        res_senderr = 1; #10; res_senderr = 0; #10;
        if (senderr !== 0) 
            $fatal(1, "FAIL: Send error not cleared after res_senderr asserted [REQ_03]");
    endtask

    task test_prescaler();
        // [REQ_04] Test prescaler values
        for (int i = 0; i < 8; i++) begin
            prescaller = i; #10;
            // Check expected terminal counts
            if (prescaller == 0 && sck !== 0) 
                $fatal(1, "FAIL: Prescaler 0 did not produce expected clock [REQ_04]");
            else if (prescaller == 1 && sck !== 1) 
                $fatal(1, "FAIL: Prescaler 1 did not produce expected clock [REQ_04]");
            else if (prescaller == 2 && sck !== 3) 
                $fatal(1, "FAIL: Prescaler 2 did not produce expected clock [REQ_04]");
            else if (prescaller == 3 && sck !== 7) 
                $fatal(1, "FAIL: Prescaler 3 did not produce expected clock [REQ_04]");
            else if (prescaller == 4 && sck !== 15) 
                $fatal(1, "FAIL: Prescaler 4 did not produce expected clock [REQ_04]");
            else if (prescaller == 5 && sck !== 31) 
                $fatal(1, "FAIL: Prescaler 5 did not produce expected clock [REQ_04]");
            else if (prescaller == 6 && sck !== 63) 
                $fatal(1, "FAIL: Prescaler 6 did not produce expected clock [REQ_04]");
            else if (prescaller == 7 && sck !== 127) 
                $fatal(1, "FAIL: Prescaler 7 did not produce expected clock [REQ_04]");
        end
    endtask

    task test_idle_with_data();
        // [REQ_05] Idle with data in buffer
        data = 8'hDD; wr = 1; #10; wr = 0; #10;
        if (ss !== 0) 
            $fatal(1, "FAIL: Slave select not asserted when data is present [REQ_05]");
    endtask

    task test_busy_state();
        // [REQ_06] Busy state behavior
        data = 8'hEE; wr = 1; #10; wr = 0; #10;
        if (ss !== 0) 
            $fatal(1, "FAIL: Slave select not asserted during busy state [REQ_06]");
        // Simulate prescaler counting
        prescaller = 3'b001; // Set prescaler to 1
        #10; // Wait for clock to toggle
        if (sck !== 1) 
            $fatal(1, "FAIL: SPI clock not toggled correctly during busy state [REQ_06]");
    endtask

    task test_data_shift();
        // [REQ_07] Data shifting behavior
        data = 8'hFF; wr = 1; #10; wr = 0; #10;
        // Simulate MISO input
        miso = 1; #10; // Wait for clock edge
        if (mosi !== 1) 
            $fatal(1, "FAIL: MOSI did not shift correctly [REQ_07]");
    endtask

    task test_word_completion();
        // [REQ_08] Word completion behavior
        data = 8'hAA; wr = 1; #10; wr = 0; #10;
        // Simulate completion
        if (charreceived !== 1) 
            $fatal(1, "FAIL: Character received flag not set after word completion [REQ_08]");
    endtask

    task test_character_received();
        // [REQ_09] Character received behavior
        data = 8'hBB; wr = 1; #10; wr = 0; #10;
        #10; // Wait for processing
        if (charreceived !== 1) 
            $fatal(1, "FAIL: Character received flag not set after writing data [REQ_09]");
    endtask

    task test_read_active();
        // [REQ_10] Read active behavior
        rd = 1; #10;
        if (data !== 8'hBB) 
            $fatal(1, "FAIL: Data read does not match expected value [REQ_10]");
        rd = 0; #10;
    endtask

    task test_spi_clock();
        // [REQ_11] SPI clock generation
        mode = 2'b00; // Set mode 0
        #10; // Wait for clock to settle
        if (sck !== 0) 
            $fatal(1, "FAIL: SPI clock not generated correctly for mode 0 [REQ_11]");
        mode = 2'b01; // Set mode 1
        #10; // Wait for clock to settle
        if (sck !== 1) 
            $fatal(1, "FAIL: SPI clock not generated correctly for mode 1 [REQ_11]");
    endtask

    task test_mosi_output();
        // [REQ_12] MOSI output behavior
        #10; // Wait for any previous operations to settle
        if (ss === 0 && mosi !== data) 
            $fatal(1, "FAIL: MOSI output does not match data when SS is low [REQ_12]");
        if (ss === 1 && mosi !== 1'bz) 
            $fatal(1, "FAIL: MOSI output not high-impedance when SS is high [REQ_12]");
    endtask

    task test_char_received();
        // [REQ_13] Character received output behavior
        if (charreceived !== (senderr ^ buffempty)) 
            $fatal(1, "FAIL: Character received flag does not match expected XOR of flags [REQ_13]");
    endtask

endmodule
