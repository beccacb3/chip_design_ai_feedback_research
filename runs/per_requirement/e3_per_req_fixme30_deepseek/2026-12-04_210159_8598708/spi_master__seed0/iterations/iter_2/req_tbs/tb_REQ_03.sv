module tb_REQ_03;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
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
    
    // Testbench control signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
    assign data = data_enable ? data_drive : 8'hZ;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(8),
        .PRESCALLER_SIZE(8)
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            res_senderr = 0;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            data_enable = 0;
            data_drive = 8'h00;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] value);
        begin
            @(posedge clk);
            #1;
            data_enable = 1;
            data_drive = value;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_enable = 0;
        end
    endtask
    
    // Task to wait for buffer to become full (buffempty deasserted)
    task wait_for_buffer_full();
        begin
            // Wait up to 100 clock cycles for buffer to become full
            repeat (100) begin
                @(posedge clk);
                #1;
                if (!buffempty) begin
                    return;
                end
            end
            $fatal(1, "FAIL: [REQ_03] Buffer did not become full within timeout");
        end
    endtask
    
    // Task to check senderr value
    task check_senderr(input expected, input string check_name);
        begin
            @(posedge clk);
            #1;
            if (senderr !== expected) begin
                $fatal(1, "FAIL: [REQ_03] %s - senderr = %b, expected %b", check_name, senderr, expected);
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        data_enable = 0;
        data_drive = 8'h00;
        
        // Reset DUT
        reset_dut();
        
        // Check initial state - senderr should be 0 after reset
        check_senderr(0, "initial reset state");
        
        // Test 1: write_when_full
        // First write to fill buffer
        write_data(8'hA5);
        
        // Wait for buffer to become full (buffempty deasserted)
        wait_for_buffer_full();
        
        // Attempt second write while buffer is full
        write_data(8'h5A);
        #1;
        
        // Check that senderr is asserted
        check_senderr(1, "write when full");
        
        // Test 2: clear_error
        // Assert res_senderr to clear the error
        @(posedge clk);
        #1;
        res_senderr = 1;
        @(posedge clk);
        #1;
        res_senderr = 0;
        
        // Check that senderr is cleared
        check_senderr(0, "clear error with res_senderr");
        
        // Test 3: reset_clear_error
        // Generate error again
        write_data(8'hA5);
        wait_for_buffer_full();
        write_data(8'h5A);
        #1;
        check_senderr(1, "error before reset");
        
        // Assert reset to clear error
        @(posedge clk);
        #1;
        rst = 1;
        @(posedge clk);
        #1;
        rst = 0;
        
        // Check that senderr is cleared after reset
        check_senderr(0, "clear error with reset");
        
        // Additional check: verify senderr stays low after reset with no error
        @(posedge clk);
        #1;
        check_senderr(0, "senderr remains low after reset");
        
        // All tests passed
        $display("PASS: [REQ_03]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_03] Testbench timeout");
    end

endmodule
