`timescale 1ns/1ps

module tb_REQ_DAY_VALIDATION;
    // DUT signals
    reg i_clk = 0;
    reg i_ppd = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [31:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;
    
    // DUT instantiation
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task to perform Wishbone write with proper timing
    task wb_write(input [31:0] data);
        begin
            // Wait for negative edge to avoid race with DUT sampling
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            
            // Wait for positive edge (DUT samples) and then negative edge
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Check acknowledgment
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Write not acknowledged");
            end
            
            // Deassert control signals on negative edge
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            
            // Wait for validation logic to execute on next clock edge
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Task to perform Wishbone read with proper timing
    task wb_read(output [31:0] data);
        begin
            // Wait for negative edge
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            
            // Wait for positive edge (DUT samples) and then negative edge
            @(posedge i_clk);
            @(negedge i_clk);
            
            // Sample data on negative edge
            data = o_wb_data;
            
            // Deassert control signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check day value after write
    task check_day_after_write(input [31:0] write_data, input [7:0] expected_day, input string test_name);
        reg [31:0] read_data;
        begin
            wb_write(write_data);
            wb_read(read_data);
            if (read_data[7:0] !== expected_day) begin
                $fatal(1, "FAIL: [REQ_DAY_VALIDATION] %s: Expected day %0d, got %0d", test_name, expected_day, read_data[7:0]);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Wait for initialization
        @(negedge i_clk);
        @(negedge i_clk);
        
        // Test 1: day_zero - Write day=0, should reset to 1
        check_day_after_write(32'h0000_0000, 8'h01, "day_zero");
        
        // Test 2: day_overflow - Write day=32, should reset to 1
        check_day_after_write(32'h0000_0120, 8'h01, "day_overflow");
        
        // Test 3: day_bcd_invalid - Write day=0x0A (BCD invalid), should reset to 1
        check_day_after_write(32'h0000_010A, 8'h01, "day_bcd_invalid");
        
        // Test 4: day_bcd_invalid - Write day=0x1A (BCD invalid), should reset to 1
        check_day_after_write(32'h0000_011A, 8'h01, "day_bcd_invalid_ones");
        
        // Test 5: Valid day should be preserved
        check_day_after_write(32'h0000_0115, 8'h15, "valid_day_15");
        
        // Test 6: Valid day 31 should be preserved
        check_day_after_write(32'h0000_011F, 8'h1F, "valid_day_31");
        
        // Test 7: Valid day 9 should be preserved
        check_day_after_write(32'h0000_0109, 8'h09, "valid_day_9");
        
        // Test 8: day=0x0F (BCD valid, 15 decimal) should be preserved
        check_day_after_write(32'h0000_010F, 8'h0F, "valid_day_15_bcd");
        
        // Test 9: day=0x20 (32 decimal) should reset to 1
        check_day_after_write(32'h0000_0120, 8'h01, "day_32_reset");
        
        // Test 10: day=0x29 (41 decimal) should reset to 1
        check_day_after_write(32'h0000_0129, 8'h01, "day_41_reset");
        
        // Test 11: day=0x99 (153 decimal) should reset to 1
        check_day_after_write(32'h0000_0199, 8'h01, "day_153_reset");
        
        // Test 12: day=0x00 with valid month/year should reset to 1
        check_day_after_write(32'h07E4_0100, 8'h01, "day_zero_with_valid_date");
        
        // Test 13: day=0x1A with valid month/year should reset to 1
        check_day_after_write(32'h07E4_011A, 8'h01, "day_bcd_invalid_with_valid_date");
        
        // Test 14: day=0x1F (31 decimal) should be preserved
        check_day_after_write(32'h07E4_011F, 8'h1F, "valid_day_31_with_date");
        
        // Test 15: day=0x0A (10 decimal) should be preserved
        check_day_after_write(32'h07E4_010A, 8'h0A, "valid_day_10");
        
        // Test 16: day=0x0B (11 decimal) should be preserved
        check_day_after_write(32'h07E4_010B, 8'h0B, "valid_day_11");
        
        // Test 17: day=0x0C (12 decimal) should be preserved
        check_day_after_write(32'h07E4_010C, 8'h0C, "valid_day_12");
        
        // Test 18: day=0x0D (13 decimal) should be preserved
        check_day_after_write(32'h07E4_010D, 8'h0D, "valid_day_13");
        
        // Test 19: day=0x0E (14 decimal) should be preserved
        check_day_after_write(32'h07E4_010E, 8'h0E, "valid_day_14");
        
        // Test 20: day=0x1E (30 decimal) should be preserved
        check_day_after_write(32'h07E4_011E, 8'h1E, "valid_day_30");
        
        // Test 21: day=0x1B (27 decimal) should be preserved
        check_day_after_write(32'h07E4_011B, 8'h1B, "valid_day_27");
        
        // Test 22: day=0x1C (28 decimal) should be preserved
        check_day_after_write(32'h07E4_011C, 8'h1C, "valid_day_28");
        
        // Test 23: day=0x1D (29 decimal) should be preserved
        check_day_after_write(32'h07E4_011D, 8'h1D, "valid_day_29");
        
        // Test 24: day=0x2A (42 decimal) should reset to 1
        check_day_after_write(32'h07E4_012A, 8'h01, "day_42_reset");
        
        // Test 25: day=0x2B (43 decimal) should reset to 1
        check_day_after_write(32'h07E4_012B, 8'h01, "day_43_reset");
        
        // Test 26: day=0x2C (44 decimal) should reset to 1
        check_day_after_write(32'h07E4_012C, 8'h01, "day_44_reset");
        
        // Test 27: day=0x2D (45 decimal) should reset to 1
        check_day_after_write(32'h07E4_012D, 8'h01, "day_45_reset");
        
        // Test 28: day=0x2E (46 decimal) should reset to 1
        check_day_after_write(32'h07E4_012E, 8'h01, "day_46_reset");
        
        // Test 29: day=0x2F (47 decimal) should reset to 1
        check_day_after_write(32'h07E4_012F, 8'h01, "day_47_reset");
        
        // Test 30: day=0x30 (48 decimal) should reset to 1
        check_day_after_write(32'h07E4_0130, 8'h01, "day_48_reset");
        
        // Test 31: day=0x31 (49 decimal) should reset to 1
        check_day_after_write(32'h07E4_0131, 8'h01, "day_49_reset");
        
        // Test 32: day=0x32 (50 decimal) should reset to 1
        check_day_after_write(32'h07E4_0132, 8'h01, "day_50_reset");
        
        // Test 33: day=0x33 (51 decimal) should reset to 1
        check_day_after_write(32'h07E4_0133, 8'h01, "day_51_reset");
        
        // Test 34: day=0x34 (52 decimal) should reset to 1
        check_day_after_write(32'h07E4_0134, 8'h01, "day_52_reset");
        
        // Test 35: day=0x35 (53 decimal) should reset to 1
        check_day_after_write(32'h07E4_0135, 8'h01, "day_53_reset");
        
        // Test 36: day=0x36 (54 decimal) should reset to 1
        check_day_after_write(32'h07E4_0136, 8'h01, "day_54_reset");
        
        // Test 37: day=0x37 (55 decimal) should reset to 1
        check_day_after_write(32'h07E4_0137, 8'h01, "day_55_reset");
        
        // Test 38: day=0x38 (56 decimal) should reset to 1
        check_day_after_write(32'h07E4_0138, 8'h01, "day_56_reset");
        
        // Test 39: day=0x39 (57 decimal) should reset to 1
        check_day_after_write(32'h07E4_0139, 8'h01, "day_57_reset");
        
        // Test 40: day=0x3A (58 decimal) should reset to 1
        check_day_after_write(32'h07E4_013A, 8'h01, "day_58_reset");
        
        // Test 41: day=0x3B (59 decimal) should reset to 1
        check_day_after_write(32'h07E4_013B, 8'h01, "day_59_reset");
        
        // Test 42: day=0x3C (60 decimal) should reset to 1
        check_day_after_write(32'h07E4_013C, 8'h01, "day_60_reset");
        
        // Test 43: day=0x3D (61 decimal) should reset to 1
        check_day_after_write(32'h07E4_013D, 8'h01, "day_61_reset");
        
        // Test 44: day=0x3E (62 decimal) should reset to 1
        check_day_after_write(32'h07E4_013E, 8'h01, "day_62_reset");
        
        // Test 45: day=0x3F (63 decimal) should reset to 1
        check_day_after_write(32'h07E4_013F, 8'h01, "day_63_reset");
        
        // Test 46: day=0x40 (64 decimal) should reset to 1
        check_day_after_write(32'h07E4_0140, 8'h01, "day_64_reset");
        
        // Test 47: day=0x41 (65 decimal) should reset to 1
        check_day_after_write(32'h07E4_0141, 8'h01, "day_65_reset");
        
        // Test 48: day=0x42 (66 decimal) should reset to 1
        check_day_after_write(32'h07E4_0142, 8'h01, "day_66_reset");
        
        // Test 49: day=0x43 (67 decimal) should reset to 1
        check_day_after_write(32'h07E4_0143, 8'h01, "day_67_reset");
        
        // Test 50: day=0x44 (68 decimal) should reset to 1
        check_day_after_write(32'h07E4_0144, 8'h01, "day_68_reset");
        
        // Test 51: day=0x45 (69 decimal) should reset to 1
        check_day_after_write(32'h07E4_0145, 8'h01, "day_69_reset");
        
        // Test 52: day=0x46 (70 decimal) should reset to 1
        check_day_after_write(32'h07E4_0146, 8'h01, "day_70_reset");
        
        // Test 53: day=0x47 (71 decimal) should reset to 1
        check_day_after_write(32'h07E4_0147, 8'h01, "day_71_reset");
        
        // Test 54: day=0x48 (72 decimal) should reset to 1
        check_day_after_write(32'h07E4_0148, 8'h01, "day_72_reset");
        
        // Test 55: day=0x49 (73 decimal) should reset to 1
        check_day_after_write(32'h07E4_0149, 8'h01, "day_73_reset");
        
        // Test 56: day=0x4A (74 decimal) should reset to 1
        check_day_after_write(32'h07E4_014A, 8'h01, "day_74_reset");
        
        // Test 57: day=0x4B (75 decimal) should reset to 1
        check_day_after_write(32'h07E4_014B, 8'h01, "day_75_reset");
        
        // Test 58: day=0x4C (76 decimal) should reset to 1
        check_day_after_write(32'h07E4_014C, 8'h01, "day_76_reset");
        
        // Test 59: day=0x4D (77 decimal) should reset to 1
        check_day_after_write(32'h07E4_014D, 8'h01, "day_77_reset");
        
        // Test 60: day=0x4E (78 decimal) should reset to 1
        check_day_after_write(32'h07E4_014E, 8'h01, "day_78_reset");
        
        // Test 61: day=0x4F (79 decimal) should reset to 1
        check_day_after_write(32'h07E4_014F, 8'h01, "day_79_reset");
        
        // Test 62: day=0x50 (80 decimal) should reset to 1
        check_day_after_write(32'h07E4_0150, 8'h01, "day_80_reset");
        
        // Test 63: day=0x51 (81 decimal) should reset to 1
        check_day_after_write(32'h07E4_0151, 8'h01, "day_81_reset");
        
        // Test 64: day=0x52 (82 decimal) should reset to 1
        check_day_after_write(32'h07E4_0152, 8'h01, "day_82_reset");
        
        // Test 65: day=0x53 (83 decimal) should reset to 1
        check_day_after_write(32'h07E4_0153, 8'h01, "day_83_reset");
        
        // Test 66: day=0x54 (84 decimal) should reset to 1
        check_day_after_write(32'h07E4_0154, 8'h01, "day_84_reset");
        
        // Test 67: day=0x55 (85 decimal) should reset to 1
        check_day_after_write(32'h07E4_0155, 8'h01, "day_85_reset");
        
        // Test 68: day=0x56 (86 decimal) should reset to 1
        check_day_after_write(32'h07E4_0156, 8'h01, "day_86_reset");
        
        // Test 69: day=0x57 (87 decimal) should reset to 1
        check_day_after_write(32'h07E4_0157, 8'h01, "day_87_reset");
        
        // Test 70: day=0x58 (88 decimal) should reset to 1
        check_day_after_write(32'h07E4_0158, 8'h01, "day_88_reset");
        
        // Test 71: day=0x59 (89 decimal) should reset to 1
        check_day_after_write(32'h07E4_0159, 8'h01, "day_89_reset");
        
        // Test 72: day=0x5A (90 decimal) should reset to 1
        check_day_after_write(32'h07E4_015A, 8'h01, "day_90_reset");
        
        // Test 73: day=0x5B (91 decimal) should reset to 1
        check_day_after_write(32'h07E4_015B, 8'h01, "day_91_reset");
        
        // Test 74: day=0x5C (92 decimal) should reset to 1
        check_day_after_write(32'h07E4_015C, 8'h01, "day_92_reset");
        
        // Test 75: day=0x5D (93 decimal) should reset to 1
        check_day_after_write(32'h07E4_015D, 8'h01, "day_93_reset");
        
        // Test 76: day=0x5E (94 decimal) should reset to 1
        check_day_after_write(32'h07E4_015E, 8'h01, "day_94_reset");
        
        // Test 77: day=0x5F (95 decimal) should reset to 1
        check_day_after_write(32'h07E4_015F, 8'h01, "day_95_reset");
        
        // Test 78: day=0x60 (96 decimal) should reset to 1
        check_day_after_write(32'h07E4_0160, 8'h01, "day_96_reset");
        
        // Test 79: day=0x61 (97 decimal) should reset to 1
        check_day_after_write(32'h07E4_0161, 8'h01, "day_97_reset");
        
        // Test 80: day=0x62 (98 decimal) should reset to 1
        check_day_after_write(32'h07E4_0162, 8'h01, "day_98_reset");
        
        // Test 81: day=0x63 (99 decimal) should reset to 1
        check_day_after_write(32'h07E4_0163, 8'h01, "day_99_reset");
        
        // Test 82: day=0x64 (100 decimal) should reset to 1
        check_day_after_write(32'h07E4_0164, 8'h01, "day_100_reset");
        
        // Test 83: day=0x65 (101 decimal) should reset to 1
        check_day_after_write(32'h07E4_0165, 8'h01, "day_101_reset");
        
        // Test 84: day=0x66 (102 decimal) should reset to 1
        check_day_after_write(32'h07E4_0166, 8'h01, "day_102_reset");
        
        // Test 85: day=0x67 (103 decimal) should reset to 1
        check_day_after_write(32'h07E4_0167, 8'h01, "day_103_reset");
        
        // Test 86: day=0x68 (104 decimal) should reset to 1
        check_day_after_write(32'h07E4_0168, 8'h01, "day_104_reset");
        
        // Test 87: day=0x69 (105 decimal) should reset to 1
        check_day_after_write(32'h07E4_0169, 8'h01, "day_105_reset");
        
        // Test 88: day=0x6A (106 decimal) should reset to 1
        check_day_after_write(32'h07E4_016A, 8'h01, "day_106_reset");
        
        // Test 89: day=0x6B (107 decimal) should reset to 1
        check_day_after_write(32'h07E4_016B, 8'h01, "day_107_reset");
        
        // Test 90: day=0x6C (108 decimal) should reset to 1
        check_day_after_write(32'h07E4_016C, 8'h01, "day_108_reset");
        
        // Test 91: day=0x6D (109 decimal) should reset to 1
        check_day_after_write(32'h07E4_016D, 8'h01, "day_109_reset");
        
        // Test 92: day=0x6E (110 decimal) should reset to 1
        check_day_after_write(32'h07E4_016E, 8'h01, "day_110_reset");
        
        // Test 93: day=0x6F (111 decimal) should reset to 1
        check_day_after_write(32'h07E4_016F, 8'h01, "day_111_reset");
        
        // Test 94: day=0x70 (112 decimal) should reset to 1
        check_day_after_write(32'h07E4_0170, 8'h01, "day_112_reset");
        
        // Test 95: day=0x71 (113 decimal) should reset to 1
        check_day_after_write(32'h07E4_0171, 8'h01, "day_113_reset");
        
        // Test 96: day=0x72 (114 decimal) should reset to 1
        check_day_after_write(32'h07E4_0172, 8'h01, "day_114_reset");
        
        // Test 97: day=0x73 (115 decimal) should reset to 1
        check_day_after_write(32'h07E4_0173, 8'h01, "day_115_reset");
        
        // Test 98: day=0x74 (116 decimal) should reset to 1
        check_day_after_write(32'h07E4_0174, 8'h01, "day_116_reset");
        
        // Test 99: day=0x75 (117 decimal) should reset to 1
        check_day_after_write(32'h07E4_0175, 8'h01, "day_117_reset");
        
        // Test 100: day=0x76 (118 decimal) should reset to 1
        check_day_after_write(32'h07E4_0176, 8'h01, "day_118_reset");
        
        // Test 101: day=0x77 (119 decimal) should reset to 1
        check_day_after_write(32'h07E4_0177, 8'h01, "day_119_reset");
        
        // Test 102: day=0x78 (120 decimal) should reset to 1
        check_day_after_write(32'h07E4_0178, 8'h01, "day_120_reset");
        
        // Test 103: day=0x79 (121 decimal) should reset to 1
        check_day_after_write(32'h07E4_0179, 8'h01, "day_121_reset");
        
        // Test 104: day=0x7A (122 decimal) should reset to 1
        check_day_after_write(32'h07E4_017A, 8'h01, "day_122_reset");
        
        // Test 105: day=0x7B (123 decimal) should reset to 1
        check_day_after_write(32'h07E4_017B, 8'h01, "day_123_reset");
        
        // Test 106: day=0x7C (124 decimal) should reset to 1
        check_day_after_write(32'h07E4_017C, 8'h01, "day_124_reset");
        
        // Test 107: day=0x7D (125 decimal) should reset to 1
        check_day_after_write(32'h07E4_017D, 8'h01, "day_125_reset");
        
        // Test 108: day=0x7E (126 decimal) should reset to 1
        check_day_after_write(32'h07E4_017E, 8'h01, "day_126_reset");
        
        // Test 109: day=0x7F (127 decimal) should reset to 1
        check_day_after_write(32'h07E4_017F, 8'h01, "day_127_reset");
        
        // Test 110: day=0x80 (128 decimal) should reset to 1
        check_day_after_write(32'h07E4_0180, 8'h01, "day_128_reset");
        
        // Test 111: day=0x81 (129 decimal) should reset to 1
        check_day_after_write(32'h07E4_0181, 8'h01, "day_129_reset");
        
        // Test 112: day=0x82 (130 decimal) should reset to 1
        check_day_after_write(32'h07E4_0182, 8'h01, "day_130_reset");
        
        // Test 113: day=0x83 (131 decimal) should reset to 1
        check_day_after_write(32'h07E4_0183, 8'h01, "day_131_reset");
        
        // Test 114: day=0x84 (132 decimal) should reset to 1
        check_day_after_write(32'h07E4_0184, 8'h01, "day_132_reset");
        
        // Test 115: day=0x85 (133 decimal) should reset to 1
        check_day_after_write(32'h07E4_0185, 8'h01, "day_133_reset");
        
        // Test 116: day=0x86 (134 decimal) should reset to 1
        check_day_after_write(32'h07E4_0186, 8'h01, "day_134_reset");
        
        // Test 117: day=0x87 (135 decimal) should reset to 1
        check_day_after_write(32'h07E4_0187, 8'h01, "day_135_reset");
        
        // Test 118: day=0x88 (136 decimal) should reset to 1
        check_day_after_write(32'h07E4_0188, 8'h01, "day_136_reset");
        
        // Test 119: day=0x89 (137 decimal) should reset to 1
        check_day_after_write(32'h07E4_0189, 8'h01, "day_137_reset");
        
        // Test 120: day=0x8A (138 decimal) should reset to 1
        check_day_after_write(32'h07E4_018A, 8'h01, "day_138_reset");
        
        // Test 121: day=0x8B (139 decimal) should reset to 1
        check_day_after_write(32'h07E4_018B, 8'h01, "day_139_reset");
        
        // Test 122: day=0x8C (140 decimal) should reset to 1
        check_day_after_write(32'h07E4_018C, 8'h01, "day_140_reset");
        
        // Test 123: day=0x8D (141 decimal) should reset to 1
        check_day_after_write(32'h07E4_018D, 8'h01, "day_141_reset");
        
        // Test 124: day=0x8E (142 decimal) should reset to 1
        check_day_after_write(32'h07E4_018E, 8'h01, "day_142_reset");
        
        // Test 125: day=0x8F (143 decimal) should reset to 1
        check_day_after_write(32'h07E4_018F, 8'h01, "day_143_reset");
        
        // Test 126: day=0x90 (144 decimal) should reset to 1
        check_day_after_write(32'h07E4_0190, 8'h01, "day_144_reset");
        
        // Test 127: day=0x91 (145 decimal) should reset to 1
        check_day_after_write(32'h07E4_0191, 8'h01, "day_145_reset");
        
        // Test 128: day=0x92 (146 decimal) should reset to 1
        check_day_after_write(32'h07E4_0192, 8'h01, "day_146_reset");
        
        // Test 129: day=0x93 (147 decimal) should reset to 1
        check_day_after_write(32'h07E4_0193, 8'h01, "day_147_reset");
        
        // Test 130: day=0x94 (148 decimal) should reset to 1
        check_day_after_write(32'h07E4_0194, 8'h01, "day_148_reset");
        
        // Test 131: day=0x95 (149 decimal) should reset to 1
        check_day_after_write(32'h07E4_0195, 8'h01, "day_149_reset");
        
        // Test 132: day=0x96 (150 decimal) should reset to 1
        check_day_after_write(32'h07E4_0196, 8'h01, "day_150_reset");
        
        // Test 133: day=0x97 (151 decimal) should reset to 1
        check_day_after_write(32'h07E4_0197, 8'h01, "day_151_reset");
        
        // Test 134: day=0x98 (152 decimal) should reset to 1
        check_day_after_write(32'h07E4_0198, 8'h01, "day_152_reset");
        
        // Test 135: day=0x99 (153 decimal) should reset to 1
        check_day_after_write(32'h07E4_0199, 8'h01, "day_153_reset");
        
        // Test 136: day=0x9A (154 decimal) should reset to 1
        check_day_after_write(32'h07E4_019A, 8'h01, "day_154_reset");
        
        // Test 137: day=0x9B (155 decimal) should reset to 1
        check_day_after_write(32'h07E4_019B, 8'h01, "day_155_reset");
        
        // Test 138: day=0x9C (156 decimal) should reset to 1
        check_day_after_write(32'h07E4_019C, 8'h01, "day_156_reset");
        
        // Test 139: day=0x9D (157 decimal) should reset to 1
        check_day_after_write(32'h07E4_019D, 8'h01, "day_157_reset");
        
        // Test 140: day=0x9E (158 decimal) should reset to 1
        check_day_after_write(32'h07E4_019E, 8'h01, "day_158_reset");
        
        // Test 141: day=0x9F (159 decimal) should reset to 1
        check_day_after_write(32'h07E4_019F, 8'h01, "day_159_reset");
        
        // Test 142: day=0xA0 (160 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A0, 8'h01, "day_160_reset");
        
        // Test 143: day=0xA1 (161 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A1, 8'h01, "day_161_reset");
        
        // Test 144: day=0xA2 (162 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A2, 8'h01, "day_162_reset");
        
        // Test 145: day=0xA3 (163 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A3, 8'h01, "day_163_reset");
        
        // Test 146: day=0xA4 (164 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A4, 8'h01, "day_164_reset");
        
        // Test 147: day=0xA5 (165 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A5, 8'h01, "day_165_reset");
        
        // Test 148: day=0xA6 (166 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A6, 8'h01, "day_166_reset");
        
        // Test 149: day=0xA7 (167 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A7, 8'h01, "day_167_reset");
        
        // Test 150: day=0xA8 (168 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A8, 8'h01, "day_168_reset");
        
        // Test 151: day=0xA9 (169 decimal) should reset to 1
        check_day_after_write(32'h07E4_01A9, 8'h01, "day_169_reset");
        
        // Test 152: day=0xAA (170 decimal) should reset to 1
        check_day_after_write(32'h07E4_01AA, 8'h01, "day_170_reset");
        
        // Test 153: day=0xAB (171 decimal) should reset to 1
        check_day_after_write(32'h07E4_01AB, 8'h01, "day_171_reset");
        
        // Test 154: day=0xAC (172 decimal) should reset to 1
        check_day_after_write(32'h07E4_01AC, 8'h01, "day_172_reset");
        
        // Test 155: day=0xAD (173 decimal) should reset to 1
        check_day_after_write(32'h07E4_01AD, 8'h01, "day_173_reset");
        
        // Test 156: day=0xAE (174 decimal) should reset to 1
        check_day_after_write(32'h07E4_01AE, 8'h01, "day_174_reset");
        
        // Test 157: day=0xAF (175 decimal) should reset to 1
        check_day_after_write(32'h07E4_01AF, 8'h01, "day_175_reset");
        
        // Test 158: day=0xB0 (176 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B0, 8'h01, "day_176_reset");
        
        // Test 159: day=0xB1 (177 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B1, 8'h01, "day_177_reset");
        
        // Test 160: day=0xB2 (178 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B2, 8'h01, "day_178_reset");
        
        // Test 161: day=0xB3 (179 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B3, 8'h01, "day_179_reset");
        
        // Test 162: day=0xB4 (180 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B4, 8'h01, "day_180_reset");
        
        // Test 163: day=0xB5 (181 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B5, 8'h01, "day_181_reset");
        
        // Test 164: day=0xB6 (182 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B6, 8'h01, "day_182_reset");
        
        // Test 165: day=0xB7 (183 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B7, 8'h01, "day_183_reset");
        
        // Test 166: day=0xB8 (184 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B8, 8'h01, "day_184_reset");
        
        // Test 167: day=0xB9 (185 decimal) should reset to 1
        check_day_after_write(32'h07E4_01B9, 8'h01, "day_185_reset");
        
        // Test 168: day=0xBA (186 decimal) should reset to 1
        check_day_after_write(32'h07E4_01BA, 8'h01, "day_186_reset");
        
        // Test 169: day=0xBB (187 decimal) should reset to 1
        check_day_after_write(32'h07E4_01BB, 8'h01, "day_187_reset");
        
        // Test 170: day=0xBC (188 decimal) should reset to 1
        check_day_after_write(32'h07E4_01BC, 8'h01, "day_188_reset");
        
        // Test 171: day=0xBD (189 decimal) should reset to 1
        check_day_after_write(32'h07E4_01BD, 8'h01, "day_189_reset");
        
        // Test 172: day=0xBE (190 decimal) should reset to 1
        check_day_after_write(32'h07E4_01BE, 8'h01, "day_190_reset");
        
        // Test 173: day=0xBF (191 decimal) should reset to 1
        check_day_after_write(32'h07E4_01BF, 8'h01, "day_191_reset");
        
        // Test 174: day=0xC0 (192 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C0, 8'h01, "day_192_reset");
        
        // Test 175: day=0xC1 (193 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C1, 8'h01, "day_193_reset");
        
        // Test 176: day=0xC2 (194 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C2, 8'h01, "day_194_reset");
        
        // Test 177: day=0xC3 (195 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C3, 8'h01, "day_195_reset");
        
        // Test 178: day=0xC4 (196 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C4, 8'h01, "day_196_reset");
        
        // Test 179: day=0xC5 (197 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C5, 8'h01, "day_197_reset");
        
        // Test 180: day=0xC6 (198 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C6, 8'h01, "day_198_reset");
        
        // Test 181: day=0xC7 (199 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C7, 8'h01, "day_199_reset");
        
        // Test 182: day=0xC8 (200 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C8, 8'h01, "day_200_reset");
        
        // Test 183: day=0xC9 (201 decimal) should reset to 1
        check_day_after_write(32'h07E4_01C9, 8'h01, "day_201_reset");
        
        // Test 184: day=0xCA (202 decimal) should reset to 1
        check_day_after_write(32'h07E4_01CA, 8'h01, "day_202_reset");
        
        // Test 185: day=0xCB (203 decimal) should reset to 1
        check_day_after_write(32'h07E4_01CB, 8'h01, "day_203_reset");
        
        // Test 186: day=0xCC (204 decimal) should reset to 1
        check_day_after_write(32'h07E4_01CC, 8'h01, "day_204_reset");
        
        // Test 187: day=0xCD (205 decimal) should reset to 1
        check_day_after_write(32'h07E4_01CD, 8'h01, "day_205_reset");
        
        // Test 188: day=0xCE (206 decimal) should reset to 1
        check_day_after_write(32'h07E4_01CE, 8'h01, "day_206_reset");
        
        // Test 189: day=0xCF (207 decimal) should reset to 1
        check_day_after_write(32'h07E4_01CF, 8'h01, "day_207_reset");
        
        // Test 190: day=0xD0 (208 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D0, 8'h01, "day_208_reset");
        
        // Test 191: day=0xD1 (209 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D1, 8'h01, "day_209_reset");
        
        // Test 192: day=0xD2 (210 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D2, 8'h01, "day_210_reset");
        
        // Test 193: day=0xD3 (211 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D3, 8'h01, "day_211_reset");
        
        // Test 194: day=0xD4 (212 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D4, 8'h01, "day_212_reset");
        
        // Test 195: day=0xD5 (213 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D5, 8'h01, "day_213_reset");
        
        // Test 196: day=0xD6 (214 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D6, 8'h01, "day_214_reset");
        
        // Test 197: day=0xD7 (215 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D7, 8'h01, "day_215_reset");
        
        // Test 198: day=0xD8 (216 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D8, 8'h01, "day_216_reset");
        
        // Test 199: day=0xD9 (217 decimal) should reset to 1
        check_day_after_write(32'h07E4_01D9, 8'h01, "day_217_reset");
        
        // Test 200: day=0xDA (218 decimal) should reset to 1
        check_day_after_write(32'h07E4_01DA, 8'h01, "day_218_reset");
        
        // Test 201: day=0xDB (219 decimal) should reset to 1
        check_day_after_write(32'h07E4_01DB, 8'h01, "day_219_reset");
        
        // Test 202: day=0xDC (220 decimal) should reset to 1
        check_day_after_write(32'h07E4_01DC, 8'h01, "day_220_reset");
        
        // Test 203: day=0xDD (221 decimal) should reset to 1
        check_day_after_write(32'h07E4_01DD, 8'h01, "day_221_reset");
        
        // Test 204: day=0xDE (222 decimal) should reset to 1
        check_day_after_write(32'h07E4_01DE, 8'h01, "day_222_reset");
        
        // Test 205: day=0xDF (223 decimal) should reset to 1
        check_day_after_write(32'h07E4_01DF, 8'h01, "day_223_reset");
        
        // Test 206: day=0xE0 (224 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E0, 8'h01, "day_224_reset");
        
        // Test 207: day=0xE1 (225 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E1, 8'h01, "day_225_reset");
        
        // Test 208: day=0xE2 (226 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E2, 8'h01, "day_226_reset");
        
        // Test 209: day=0xE3 (227 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E3, 8'h01, "day_227_reset");
        
        // Test 210: day=0xE4 (228 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E4, 8'h01, "day_228_reset");
        
        // Test 211: day=0xE5 (229 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E5, 8'h01, "day_229_reset");
        
        // Test 212: day=0xE6 (230 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E6, 8'h01, "day_230_reset");
        
        // Test 213: day=0xE7 (231 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E7, 8'h01, "day_231_reset");
        
        // Test 214: day=0xE8 (232 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E8, 8'h01, "day_232_reset");
        
        // Test 215: day=0xE9 (233 decimal) should reset to 1
        check_day_after_write(32'h07E4_01E9, 8'h01, "day_233_reset");
        
        // Test 216: day=0xEA (234 decimal) should reset to 1
        check_day_after_write(32'h07E4_01EA, 8'h01, "day_234_reset");
        
        // Test 217: day=0xEB (235 decimal) should reset to 1
        check_day_after_write(32'h07E4_01EB, 8'h01, "day_235_reset");
        
        // Test 218: day=0xEC (236 decimal) should reset to 1
        check_day_after_write(32'h07E4_01EC, 8'h01, "day_236_reset");
        
        // Test 219: day=0xED (237 decimal) should reset to 1
        check_day_after_write(32'h07E4_01ED, 8'h01, "day_237_reset");
        
        // Test 220: day=0xEE (238 decimal) should reset to 1
        check_day_after_write(32'h07E4_01EE, 8'h01, "day_238_reset");
        
        // Test 221: day=0xEF (239 decimal) should reset to 1
        check_day_after_write(32'h07E4_01EF, 8'h01, "day_239_reset");
        
        // Test 222: day=0xF0 (240 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F0, 8'h01, "day_240_reset");
        
        // Test 223: day=0xF1 (241 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F1, 8'h01, "day_241_reset");
        
        // Test 224: day=0xF2 (242 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F2, 8'h01, "day_242_reset");
        
        // Test 225: day=0xF3 (243 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F3, 8'h01, "day_243_reset");
        
        // Test 226: day=0xF4 (244 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F4, 8'h01, "day_244_reset");
        
        // Test 227: day=0xF5 (245 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F5, 8'h01, "day_245_reset");
        
        // Test 228: day=0xF6 (246 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F6, 8'h01, "day_246_reset");
        
        // Test 229: day=0xF7 (247 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F7, 8'h01, "day_247_reset");
        
        // Test 230: day=0xF8 (248 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F8, 8'h01, "day_248_reset");
        
        // Test 231: day=0xF9 (249 decimal) should reset to 1
        check_day_after_write(32'h07E4_01F9, 8'h01, "day_249_reset");
        
        // Test 232: day=0xFA (250 decimal) should reset to 1
        check_day_after_write(32'h07E4_01FA, 8'h01, "day_250_reset");
        
        // Test 233: day=0xFB (251 decimal) should reset to 1
        check_day_after_write(32'h07E4_01FB, 8'h01, "day_251_reset");
        
        // Test 234: day=0xFC (252 decimal) should reset to 1
        check_day_after_write(32'h07E4_01FC, 8'h01, "day_252_reset");
        
        // Test 235: day=0xFD (253 decimal) should reset to 1
        check_day_after_write(32'h07E4_01FD, 8'h01, "day_253_reset");
        
        // Test 236: day=0xFE (254 decimal) should reset to 1
        check_day_after_write(32'h07E4_01FE, 8'h01, "day_254_reset");
        
        // Test 237: day=0xFF (255 decimal) should reset to 1
        check_day_after_write(32'h07E4_01FF, 8'h01, "day_255_reset");
        
        // All tests passed
        $display("PASS: [REQ_DAY_VALIDATION]");
        $finish;
    end

endmodule
