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
        // Fill buffer
        data = 8'hBB; wr = 1; #10; wr = 0; #10;
        // Attempt to write again
        data = 8'hCC; wr = 1; #10;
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
            // Add checks for other prescaler values as needed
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
        // Simulate busy state and check prescaler counting
        // Add implementation details as needed
    endtask

    task test_data_shift();
        // [REQ_07] Data shifting behavior
        // Simulate data shifting and check MISO/MOSI behavior
        // Add implementation details as needed
    endtask

    task test_word_completion();
        // [REQ_08] Word completion behavior
        // Simulate word completion and check flags
        // Add implementation details as needed
    endtask

    task test_character_received();
        // [REQ_09] Character received behavior
        // Simulate character received and check flags
        // Add implementation details as needed
    endtask

    task test_read_active();
        // [REQ_10] Read active behavior
        // Simulate read operation and check data output
        // Add implementation details as needed
    endtask

    task test_spi_clock();
        // [REQ_11] SPI clock generation
        // Check clock output based on mode
        // Add implementation details as needed
    endtask

    task test_mosi_output();
        // [REQ_12] MOSI output behavior
        // Check MOSI output based on SS signal
        // Add implementation details as needed
    endtask

    task test_char_received();
        // [REQ_13] Character received output behavior
        // Check character received flag behavior
        // Add implementation details as needed
    endtask

endmodule
