module tb_REQ_08;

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

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        #10;
        rst = 0;
        #10;

        // Test scenarios
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();

        $display("PASS: [REQ_08]");
        $finish;
    end

    // Task to test MSB MOSI phase
    task test_msb_mosi_phase();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b10101010; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write

        // Wait for the SPI transaction to complete
        wait(charreceived);
        check_received_data(8'b10101010);
    endtask

    // Task to test LSB MOSI phase
    task test_lsb_mosi_phase();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 1; // LSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b10101010; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write

        // Wait for the SPI transaction to complete
        wait(charreceived);
        check_received_data(8'b10101010);
    endtask

    // Task to test word complete
    task test_word_complete();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b11001100; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write

        // Wait for the SPI transaction to complete
        wait(charreceived);
        check_received_data(8'b11001100);
    endtask

    // Task to test word complete with no more data
    task test_word_complete_no_more_data();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b11110000; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write

        // Wait for the SPI transaction to complete
        wait(charreceived);
        check_received_data(8'b11110000);
        
        // Check if ss is deasserted
        #10; // Wait for state to settle
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] ss should be deasserted after word complete with no more data");
        end
    endtask

    // Task to test word complete with queued data
    task test_word_complete_queued_data();
        // Setup
        prescaller = 3'b000; // Prescaler value
        lsbfirst = 0; // MSB first
        mode = 2'b00; // SPI mode 0
        data = 8'b00001111; // Data to send
        wr = 1; // Trigger write
        #10;
        wr = 0; // Release write

        // Wait for the SPI transaction to complete
        wait(charreceived);
        check_received_data(8'b00001111);
        
        // Check if ss is still asserted for queued data
        #10; // Wait for state to settle
        if (ss !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_08] ss should be asserted for queued data");
        end
    endtask

    // Function to check received data
    task check_received_data(input [WORD_LEN-1:0] expected_data);
        // Check if received data matches expected data
        if (dut.data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_08] Received data does not match expected data");
        end
    endtask

endmodule
