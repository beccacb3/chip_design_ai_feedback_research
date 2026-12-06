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

    // Reset procedure
    initial begin
        rst = 1;
        #15;
        rst = 0;
        #10;
        rst = 1;
    end

    // Test scenarios
    initial begin
        // Test case variables
        integer i;
        reg [WORD_LEN-1:0] expected_data;
        reg expected_charreceived;
        reg expected_senderr;

        // Test 1: MSB first, word complete
        lsbfirst = 0;
        mode = 2'b00; // SPI mode 0
        prescaller = 3'b000; // Prescaler value
        data = 8'b10101010; // Data to send
        wr = 0; // Initially low
        ss = 1; // Assert slave select
        #10;
        wr = 1; // Trigger write
        #10;
        wr = 0; // Deassert write

        // Wait for transmission to complete
        wait(charreceived);
        #5; // Ensure data is stable
        expected_data = 8'b10101010; // Expected received data
        check_received_data(expected_data);

        // Test 2: LSB first, word complete
        lsbfirst = 1;
        mode = 2'b01; // SPI mode 1
        data = 8'b11001100; // Data to send
        wr = 0; // Initially low
        ss = 1; // Assert slave select
        #10;
        wr = 1; // Trigger write
        #10;
        wr = 0; // Deassert write

        // Wait for transmission to complete
        wait(charreceived);
        #5; // Ensure data is stable
        expected_data = 8'b11001100; // Expected received data
        check_received_data(expected_data);

        // Test 3: Word complete with no more data
        lsbfirst = 0;
        mode = 2'b10; // SPI mode 2
        data = 8'b11110000; // Data to send
        wr = 0; // Initially low
        ss = 1; // Assert slave select
        #10;
        wr = 1; // Trigger write
        #10;
        wr = 0; // Deassert write

        // Wait for transmission to complete
        wait(charreceived);
        #5; // Ensure data is stable
        expected_data = 8'b11110000; // Expected received data
        check_received_data(expected_data);

        // Test 4: Word complete with queued data
        lsbfirst = 1;
        mode = 2'b11; // SPI mode 3
        data = 8'b00001111; // Data to send
        wr = 0; // Initially low
        ss = 1; // Assert slave select
        #10;
        wr = 1; // Trigger write
        #10;
        wr = 0; // Deassert write

        // Wait for transmission to complete
        wait(charreceived);
        #5; // Ensure data is stable
        expected_data = 8'b00001111; // Expected received data
        check_received_data(expected_data);

        // Deassert slave select after all tests
        ss = 0;

        // If all tests pass
        $display("PASS: [REQ_08]");
        $finish;
    end

    // Task to check received data
    task check_received_data(input [WORD_LEN-1:0] expected);
        // Check if the received data matches the expected data
        if (miso !== expected) begin
            $fatal(1, "FAIL: [REQ_08] Received data mismatch. Expected: %b, Got: %b", expected, miso);
        end
        // Check if send error is asserted
        if (senderr) begin
            $fatal(1, "FAIL: [REQ_08] Send error occurred during transmission.");
        end
        // Check if buffer empty flag is asserted
        if (!buffempty) begin
            $fatal(1, "FAIL: [REQ_08] Buffer should be empty after transmission.");
        end
    endtask

endmodule
