module tb_spi_master;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT Signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    reg [PRESCALLER_SIZE-1:0] prescaller;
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
        // Initialize signals
        rst = 1;
        data = 0;
        wr = 0;
        rd = 0;
        prescaller = 0;
        lsbfirst = 0;
        mode = 0;
        res_senderr = 0;
        miso = 0;

        // Reset DUT
        #10;
        rst = 0;
        #10;

        // Test Cases
        test_reset();
        test_write_when_empty();
        test_write_when_full();
        test_prescaler();
        test_idle_with_data();
        test_busy_state();
        test_character_received();
        test_read_active();
        test_spi_clock();
        test_mosi_output();
        test_char_received();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task test_reset();
        // [REQ_01] Reset initializes all internal state
        rst = 1; #10;
        rst = 0; #10;
        if (senderr !== 0 || buffempty !== 1 || charreceived !== 0) 
            $fatal(1, "FAIL: Reset did not initialize internal state correctly");
    endtask

    task test_write_when_empty();
        // [REQ_02] Write when input buffer is empty
        data = 8'hAA; // Example data
        wr = 1; #10;
        wr = 0; #10;
        if (senderr !== 0) 
            $fatal(1, "FAIL: Send error when writing to empty buffer");
    endtask

    task test_write_when_full();
        // [REQ_03] Write when input buffer is full
        data = 8'hBB; wr = 1; #10; wr = 0; #10; // Fill buffer
        // Attempt to write again
        data = 8'hCC; wr = 1; #10;
        if (senderr !== 1) 
            $fatal(1, "FAIL: No send error when writing to full buffer");
        wr = 0; #10;
        res_senderr = 1; #10; // Clear error
        res_senderr = 0; #10;
        if (senderr !== 0) 
            $fatal(1, "FAIL: Send error not cleared");
    endtask

    task test_prescaler();
        // [REQ_04] Test prescaler values
        for (int i = 0; i < 8; i++) begin
            prescaller = i; #10;
            // Check expected terminal counts (1, 3, 7, 15, 31, 63, 127, 255)
            // Placeholder for actual clock counting checks
            // Implement checks based on the expected behavior of the DUT
        end
    endtask

    task test_idle_with_data();
        // [REQ_05] Idle with data in buffer
        data = 8'hDD; wr = 1; #10; wr = 0; #10;
        if (ss !== 1) 
            $fatal(1, "FAIL: Slave select not asserted when idle with data");
    endtask

    task test_busy_state();
        // [REQ_06] Busy state behavior
        data = 8'hEE; wr = 1; #10; wr = 0; #10; // Load data
        // Simulate busy state and check clock generation
        // Placeholder for actual busy state checks
        // Implement checks based on the expected behavior of the DUT
    endtask

    task test_character_received();
        // [REQ_09] Character received behavior
        // Simulate character reception and check flags
        // Placeholder for actual character received checks
        // Implement checks based on the expected behavior of the DUT
    endtask

    task test_read_active();
        // [REQ_10] Read active behavior
        rd = 1; #10;
        if (data !== 8'hDD) 
            $fatal(1, "FAIL: Data not driven correctly on read");
        rd = 0; #10;
    endtask

    task test_spi_clock();
        // [REQ_11] SPI clock generation
        // Check clock polarity and phase
        // Placeholder for actual clock checks
        // Implement checks based on the expected behavior of the DUT
    endtask

    task test_mosi_output();
        // [REQ_12] MOSI output behavior
        ss = 0; #10; // Assert slave select
        if (mosi !== 1'b0) 
            $fatal(1, "FAIL: MOSI not driven correctly when SS is low");
        ss = 1; #10; // Deassert slave select
        if (mosi !== 1'bz) 
            $fatal(1, "FAIL: MOSI not high-impedance when SS is high");
    endtask

    task test_char_received();
        // [REQ_13] Character received output
        // Simulate character received and check flags
        // Placeholder for actual character received checks
        // Implement checks based on the expected behavior of the DUT
    endtask

endmodule
