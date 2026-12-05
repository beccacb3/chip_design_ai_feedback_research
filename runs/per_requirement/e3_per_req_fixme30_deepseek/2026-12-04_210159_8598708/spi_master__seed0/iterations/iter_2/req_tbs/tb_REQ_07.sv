module tb_REQ_07;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic [7:0] data_drive;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control
    logic [7:0] expected_data;
    int error_count;
    
    // Clock period
    localparam CLK_PERIOD = 10;
    
    // Bidirectional data bus
    assign data = (wr || rd) ? data_drive : 8'hz;
    
    // DUT instantiation
    spi_master dut (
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
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Reset task
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        res_senderr = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data_drive = write_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive = 8'h00;
    endtask
    
    // Read data from DUT
    task read_data();
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
    endtask
    
    // Wait for transmission to complete
    task wait_for_transmission();
        int wait_count;
        wait_count = 0;
        while (ss == 0 && wait_count < 200) begin
            @(negedge clk);
            wait_count++;
        end
        if (wait_count >= 200) begin
            $fatal(1, "FAIL: [REQ_07] Transmission timeout");
        end
    endtask
    
    // Test MSB first with MISO=0
    task test_msb_shift_miso_0();
        logic [7:0] test_data;
        logic [7:0] expected_received;
        int bit_count;
        logic expected_mosi;
        
        // Reset and configure
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        test_data = 8'hA5;
        expected_received = 8'h00;
        
        // Write data
        write_data(test_data);
        
        // Wait for busy state
        @(negedge clk);
        if (ss !== 0) begin
            $fatal(1, "FAIL: [REQ_07] DUT not in busy state after write");
        end
        
        // Monitor transmission - MISO stays 0
        miso = 0;
        bit_count = 0;
        while (ss == 0 && bit_count < 16) begin
            @(negedge clk);
            // Check MOSI shifting (MSB first)
            if (bit_count < 8) begin
                expected_mosi = test_data[7-bit_count];
                if (mosi !== expected_mosi) begin
                    $fatal(1, "FAIL: [REQ_07] MSB shift MOSI mismatch at bit %0d, expected %0b got %0b", 
                           bit_count, expected_mosi, mosi);
                end
            end
            bit_count++;
        end
        
        // Read received data
        read_data();
        if (data !== expected_received) begin
            $fatal(1, "FAIL: [REQ_07] MSB MISO=0 received data mismatch, expected %02h got %02h", 
                   expected_received, data);
        end
    endtask
    
    // Test MSB first with MISO=1
    task test_msb_shift_miso_1();
        logic [7:0] test_data;
        logic [7:0] expected_received;
        int bit_count;
        logic expected_mosi;
        
        // Reset and configure
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        test_data = 8'h5A;
        expected_received = 8'hFF;
        
        // Write data
        write_data(test_data);
        
        // Wait for busy state
        @(negedge clk);
        if (ss !== 0) begin
            $fatal(1, "FAIL: [REQ_07] DUT not in busy state after write");
        end
        
        // Monitor transmission - MISO stays 1
        miso = 1;
        bit_count = 0;
        while (ss == 0 && bit_count < 16) begin
            @(negedge clk);
            // Check MOSI shifting (MSB first)
            if (bit_count < 8) begin
                expected_mosi = test_data[7-bit_count];
                if (mosi !== expected_mosi) begin
                    $fatal(1, "FAIL: [REQ_07] MSB shift MOSI mismatch at bit %0d, expected %0b got %0b", 
                           bit_count, expected_mosi, mosi);
                end
            end
            bit_count++;
        end
        
        // Read received data
        read_data();
        if (data !== expected_received) begin
            $fatal(1, "FAIL: [REQ_07] MSB MISO=1 received data mismatch, expected %02h got %02h", 
                   expected_received, data);
        end
    endtask
    
    // Test LSB first with MISO=0
    task test_lsb_shift_miso_0();
        logic [7:0] test_data;
        logic [7:0] expected_received;
        int bit_count;
        logic expected_mosi;
        
        // Reset and configure
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b000;
        test_data = 8'hA5;
        expected_received = 8'h00;
        
        // Write data
        write_data(test_data);
        
        // Wait for busy state
        @(negedge clk);
        if (ss !== 0) begin
            $fatal(1, "FAIL: [REQ_07] DUT not in busy state after write");
        end
        
        // Monitor transmission - MISO stays 0
        miso = 0;
        bit_count = 0;
        while (ss == 0 && bit_count < 16) begin
            @(negedge clk);
            // Check MOSI shifting (LSB first)
            if (bit_count < 8) begin
                expected_mosi = test_data[bit_count];
                if (mosi !== expected_mosi) begin
                    $fatal(1, "FAIL: [REQ_07] LSB shift MOSI mismatch at bit %0d, expected %0b got %0b", 
                           bit_count, expected_mosi, mosi);
                end
            end
            bit_count++;
        end
        
        // Read received data
        read_data();
        if (data !== expected_received) begin
            $fatal(1, "FAIL: [REQ_07] LSB MISO=0 received data mismatch, expected %02h got %02h", 
                   expected_received, data);
        end
    endtask
    
    // Test LSB first with MISO=1
    task test_lsb_shift_miso_1();
        logic [7:0] test_data;
        logic [7:0] expected_received;
        int bit_count;
        logic expected_mosi;
        
        // Reset and configure
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b000;
        test_data = 8'h5A;
        expected_received = 8'hFF;
        
        // Write data
        write_data(test_data);
        
        // Wait for busy state
        @(negedge clk);
        if (ss !== 0) begin
            $fatal(1, "FAIL: [REQ_07] DUT not in busy state after write");
        end
        
        // Monitor transmission - MISO stays 1
        miso = 1;
        bit_count = 0;
        while (ss == 0 && bit_count < 16) begin
            @(negedge clk);
            // Check MOSI shifting (LSB first)
            if (bit_count < 8) begin
                expected_mosi = test_data[bit_count];
                if (mosi !== expected_mosi) begin
                    $fatal(1, "FAIL: [REQ_07] LSB shift MOSI mismatch at bit %0d, expected %0b got %0b", 
                           bit_count, expected_mosi, mosi);
                end
            end
            bit_count++;
        end
        
        // Read received data
        read_data();
        if (data !== expected_received) begin
            $fatal(1, "FAIL: [REQ_07] LSB MISO=1 received data mismatch, expected %02h got %02h", 
                   expected_received, data);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        error_count = 0;
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        res_senderr = 0;
        
        // Wait for reset to settle
        #(CLK_PERIOD*2);
        
        // Run all test scenarios
        test_msb_shift_miso_0();
        test_msb_shift_miso_1();
        test_lsb_shift_miso_0();
        test_lsb_shift_miso_1();
        
        // All tests passed
        $display("PASS: [REQ_07]");
        $finish;
    end
    
endmodule
