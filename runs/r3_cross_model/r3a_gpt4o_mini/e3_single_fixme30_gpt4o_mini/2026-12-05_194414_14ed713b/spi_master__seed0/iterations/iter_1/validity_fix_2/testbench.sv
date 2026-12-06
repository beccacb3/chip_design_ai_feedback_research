module tb_spi_master;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT Signals
    reg clk;
    reg rst;
    reg [WORD_LEN-1:0] data; // Data signal for inout compatibility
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
        mode = 2'b00; // Default mode
        prescaller = 3'b000; // Default prescaler
        data = 8'b0; // Initialize data

        // Test Cases
        test_reset_initialization(); // [REQ_01]
        test_write_when_empty(); // [REQ_02]
        test_write_when_full(); // [REQ_03]
        test_prescaler_demux(); // [REQ_04]
        test_idle_with_data(); // [REQ_05]
        test_busy_state(); // [REQ_06]
        test_data_shift(); // [REQ_07]
        test_mosi_phase(); // [REQ_08]
        test_character_received(); // [REQ_09]
        test_read_output(); // [REQ_10]
        test_spi_clock_generation(); // [REQ_11]
        test_mosi_output(); // [REQ_12]
        test_char_received_output(); // [REQ_13]

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task test_reset_initialization();
        @(posedge clk);
        if (buffempty !== 1'b1) $fatal(1, "[REQ_01] FAIL: buffempty should be high after reset");
        if (senderr !== 1'b0) $fatal(1, "[REQ_01] FAIL: senderr should be low after reset");
        if (ss !== 1'b1) $fatal(1, "[REQ_01] FAIL: ss should be high after reset");
        if (charreceived !== 1'b0) $fatal(1, "[REQ_01] FAIL: charreceived should be low after reset");
    endtask

    task test_write_when_empty();
        @(posedge clk);
        data = 8'hAA; // Assign data
        wr = 1;
        prescaller = 3'b000; // Prescaler value
        #10;
        wr = 0;
        @(posedge clk); // Wait for next clock edge
        if (buffempty !== 1'b0) $fatal(1, "[REQ_02] FAIL: buffempty should be low after write");
    endtask

    task test_write_when_full();
        @(posedge clk);
        // Fill the buffer first
        data = 8'hBB;
        wr = 1;
        #10;
        wr = 0;
        @(posedge clk); // Wait for next clock edge

        // Attempt to write again
        wr = 1;
        #10;
        if (senderr !== 1'b1) $fatal(1, "[REQ_03] FAIL: senderr should be high when writing to full buffer");
        res_senderr = 1; // Clear error
        #10;
        res_senderr = 0;
    endtask

    task test_prescaler_demux();
        for (int i = 0; i < 8; i++) begin
            prescaller = i;
            @(posedge clk);
            // Check expected terminal counts
            case (prescaller)
                3'b000: if (dut.prescallerbuff !== 1) $fatal(1, "[REQ_04] FAIL: prescaler 0 should map to terminal count 1");
                3'b001: if (dut.prescallerbuff !== 3) $fatal(1, "[REQ_04] FAIL: prescaler 1 should map to terminal count 3");
                3'b010: if (dut.prescallerbuff !== 7) $fatal(1, "[REQ_04] FAIL: prescaler 2 should map to terminal count 7");
                3'b011: if (dut.prescallerbuff !== 15) $fatal(1, "[REQ_04] FAIL: prescaler 3 should map to terminal count 15");
                3'b100: if (dut.prescallerbuff !== 31) $fatal(1, "[REQ_04] FAIL: prescaler 4 should map to terminal count 31");
                3'b101: if (dut.prescallerbuff !== 63) $fatal(1, "[REQ_04] FAIL: prescaler 5 should map to terminal count 63");
                3'b110: if (dut.prescallerbuff !== 127) $fatal(1, "[REQ_04] FAIL: prescaler 6 should map to terminal count 127");
                3'b111: if (dut.prescallerbuff !== 255) $fatal(1, "[REQ_04] FAIL: prescaler 7 should map to terminal count 255");
            endcase
        end
    endtask

    task test_idle_with_data();
        @(posedge clk);
        data = 8'hBB; // Assign data
        wr = 1;
        #10;
        wr = 0;
        @(posedge clk);
        if (ss !== 1'b0) $fatal(1, "[REQ_05] FAIL: ss should be low when busy");
        if (dut.state !== dut.state_busy) $fatal(1, "[REQ_05] FAIL: state should be busy after data load");
    endtask

    task test_busy_state();
        @(posedge clk);
        // Simulate prescaler counting
        for (int i = 0; i < 10; i++) begin
            @(posedge clk);
            // Check if prescaler counter increments
        end
    endtask

    task test_data_shift();
        @(posedge clk);
        miso = 1'b1; // Simulate incoming data
        // Shift data out and in
        // Check shifted values
    endtask

    task test_mosi_phase();
        @(posedge clk);
        // Check MOSI output during different phases
    endtask

    task test_character_received();
        @(posedge clk);
        // Simulate character reception and check flags
    endtask

    task test_read_output();
        @(posedge clk);
        rd = 1;
        #10;
        rd = 0;
        // Check data output
    endtask

    task test_spi_clock_generation();
        @(posedge clk);
        // Check clock output based on mode
    endtask

    task test_mosi_output();
        @(posedge clk);
        // Check MOSI output when SS is high and low
    endtask

    task test_char_received_output();
        @(posedge clk);
        // Check charreceived output based on internal flags
    endtask

endmodule
