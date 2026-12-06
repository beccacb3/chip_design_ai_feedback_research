module tb_REQ_10;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT interface signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Testbench control signals for bidirectional data bus
    logic [WORD_LEN-1:0] tb_data_out;
    logic tb_data_drive;

    // Bidirectional data bus control
    assign data = tb_data_drive ? tb_data_out : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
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

    // Clock generation
    always #5 clk = ~clk;

    // Track expected output buffer value
    logic [WORD_LEN-1:0] expected_output_buffer;

    // Task to drive miso with a specific byte value during an SPI transaction
    // This task assumes mode 0 (CPOL=0, CPHA=0) and MSB first
    task automatic drive_miso_byte(input [WORD_LEN-1:0] value);
        integer i;
        // Wait for ss to go low indicating transaction start
        @(negedge ss);
        // For mode 0, CPHA=0: first bit is sampled on first rising edge of sck
        // Drive MSB before first rising edge
        miso = value[7];
        @(posedge sck); // First bit sampled
        // Drive remaining 7 bits
        for (i = 6; i >= 0; i--) begin
            @(negedge sck);
            miso = value[i];
            @(posedge sck); // Bit sampled
        end
        // Wait for ss to go high indicating transaction end
        @(posedge ss);
        miso = 1'b0;
    endtask

    // Task to perform a write operation and wait for completion
    task automatic write_and_wait(input [WORD_LEN-1:0] tx_data, input [WORD_LEN-1:0] miso_byte);
        logic prev_charreceived;
        integer timeout_count;
        // Sample charreceived before starting the write
        prev_charreceived = charreceived;
        // Wait for buffer to be empty
        timeout_count = 0;
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
            if (timeout_count > 10000) begin
                $fatal(1, "FAIL: [REQ_10] Timeout waiting for buffempty to go high");
            end
        end
        // Fork process to drive miso during the transaction
        fork
            drive_miso_byte(miso_byte);
        join_none
        // Drive data and assert write with proper setup time
        tb_data_out = tx_data;
        tb_data_drive = 1'b1;
        wr = 1'b1;
        // Hold wr and data stable through one full clock cycle
        @(posedge clk);
        @(negedge clk);
        wr = 1'b0;
        tb_data_drive = 1'b0;
        // Wait for charreceived to toggle with timeout
        timeout_count = 0;
        while (charreceived === prev_charreceived) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
            if (timeout_count > 100000) begin
                $fatal(1, "FAIL: [REQ_10] Timeout waiting for charreceived to toggle. ss=%b, sck=%b, state likely stuck", ss, sck);
            end
        end
        // Update expected output buffer
        expected_output_buffer = miso_byte;
        // Wait for the drive_miso_byte task to complete
        wait fork;
    endtask

    // Task to check read data
    task automatic check_read_data(input [WORD_LEN-1:0] expected);
        logic [WORD_LEN-1:0] read_val;
        // Assert rd
        rd = 1'b1;
        // Small delay for combinational logic to settle
        #1;
        // Sample data bus
        read_val = data;
        // Check if data matches expected
        if (read_val !== expected) begin
            $fatal(1, "FAIL: [REQ_10] Read data mismatch. Expected: %h, Got: %h", expected, read_val);
        end
        @(posedge clk);
        rd = 1'b0;
    endtask

    // Task to check that data bus is high-impedance when rd is inactive
    task automatic check_high_impedance();
        // Ensure rd is low
        rd = 1'b0;
        // Ensure tb is not driving
        tb_data_drive = 1'b0;
        // Small delay
        #1;
        // Check that data bus is high-impedance
        if (data !== {WORD_LEN{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_10] Data bus is not high-impedance when rd is inactive. Got: %b", data);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'd0;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 0;
        tb_data_out = 0;
        tb_data_drive = 0;
        expected_output_buffer = 8'h00;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        // Test 1: read_inactive - Check that data bus is high-impedance when rd is not asserted
        $display("Test 1: Checking high-impedance when rd is inactive");
        check_high_impedance();

        // Test 2: read_active - Check that data bus drives output buffer when rd is asserted
        $display("Test 2: Checking data bus drives output buffer when rd is active");
        // Write data 0xA5, drive miso with 0x5A during transaction
        write_and_wait(8'hA5, 8'h5A);
        // Now read and check that we got 0x5A
        check_read_data(8'h5A);

        // Test 3: read_inactive again after read
        $display("Test 3: Checking high-impedance after read");
        check_high_impedance();

        // Test 4: Multiple reads without intervening write
        $display("Test 4: Checking multiple reads return same data");
        // The output buffer should still contain 0x5A
        check_read_data(8'h5A);
        check_read_data(8'h5A);
        // Check high-impedance between reads
        check_high_impedance();

        // Test 5: Write another value and verify
        $display("Test 5: Checking with different received data");
        write_and_wait(8'hFF, 8'h96);
        check_read_data(8'h96);
        check_high_impedance();

        // Test 6: Read after reset
        $display("Test 6: Checking behavior after reset");
        rst = 1'b1;
        repeat(5) @(posedge clk);
        rst = 1'b0;
        expected_output_buffer = 8'h00;
        repeat(2) @(posedge clk);
        // After reset, output buffer should be 0
        check_read_data(8'h00);
        check_high_impedance();

        // All tests passed
        $display("PASS: [REQ_10]");
        $finish;
    end

endmodule
